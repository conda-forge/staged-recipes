"""OpenLBM release-candidate smoke; no installs or publishing. Source probe is NOT acceptance."""
from __future__ import annotations

import argparse
import ctypes
import hashlib
import importlib.metadata
import json
import os
from pathlib import Path
import sys
import tempfile
import warnings
import zipfile


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def runtime_paths() -> set[Path]:
    """Snapshot absolute loaded modules without adding search directories."""
    if sys.platform.startswith('linux'):
        paths = [line.split(maxsplit=5)[-1] for line in Path('/proc/self/maps').read_text().splitlines() if len(line.split(maxsplit=5)) == 6]
        return {Path(p).resolve() for p in paths if p.startswith('/') and not p.endswith(' (deleted)')}
    if sys.platform == 'win32':
        from ctypes import wintypes
        k32 = ctypes.WinDLL('kernel32', use_last_error=True)
        psapi = ctypes.WinDLL('psapi', use_last_error=True)
        k32.GetCurrentProcess.restype = wintypes.HANDLE
        proc = k32.GetCurrentProcess()
        module_type = wintypes.HMODULE
        psapi.EnumProcessModules.argtypes = [wintypes.HANDLE, ctypes.POINTER(module_type), wintypes.DWORD, ctypes.POINTER(wintypes.DWORD)]
        psapi.EnumProcessModules.restype = wintypes.BOOL
        psapi.GetModuleFileNameExW.argtypes = [wintypes.HANDLE, module_type, wintypes.LPWSTR, wintypes.DWORD]
        psapi.GetModuleFileNameExW.restype = wintypes.DWORD
        modules = (module_type * 4096)()
        needed = wintypes.DWORD()
        if not psapi.EnumProcessModules(proc, modules, ctypes.sizeof(modules), ctypes.byref(needed)) or needed.value > ctypes.sizeof(modules):
            raise RuntimeError('Unable to enumerate all loaded modules')
        paths = set()
        for i in range(needed.value // ctypes.sizeof(module_type)):
            buf = ctypes.create_unicode_buffer(32768)
            n = psapi.GetModuleFileNameExW(proc, modules[i], buf, len(buf))
            if not n or n >= len(buf) - 1:
                raise RuntimeError('Unable to obtain loaded module path')
            paths.add(Path(buf.value).resolve())
        return paths
    raise RuntimeError('Draft currently supports Linux and Windows')


def omp_libraries(paths: set[Path]) -> set[Path]:
    names = ('libgomp', 'libomp', 'libiomp', 'vcomp')
    return {p for p in paths if p.name.lower().startswith(names)}


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument('--expected-version', required=True)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument('--wheel', type=Path, help='Exact verified wheel artifact used for install')
    mode.add_argument('--conda-prefix', type=Path, help='Activated clean test prefix; no pip over conda package')
    mode.add_argument('--source-library', type=Path, help='Explicit historical source-only/API probe; NOT package acceptance')
    args = parser.parse_args()
    assert not os.environ.get('OPENLBM_LIB'), 'A library override invalidates this smoke'
    if args.source_library is None:
        assert not os.environ.get('PYTHONPATH'), 'Run installed smoke without PYTHONPATH'
    # Capture loaded-module baseline before importing the package; a package import may itself import NumPy/NetCDF.
    preloaded = runtime_paths()
    import openlbm
    from openlbm import DryLBM, HdiffMomentumMode, VerticalScheme
    import numpy as np
    package = Path(openlbm.__file__).resolve().parent
    lib_names = ('openlbm.dll', 'libopenlbm.dll') if sys.platform == 'win32' else ('libopenlbm.so',)
    kwargs = {'lib_path': args.source_library.resolve()} if args.source_library else {}
    assert openlbm.__version__ == args.expected_version
    if args.source_library is None:
        assert importlib.metadata.version('openlbm') == args.expected_version
        expected_native = [package / name for name in lib_names if (package / name).is_file()]
        assert len(expected_native) == 1, expected_native
        expected_native = expected_native[0].resolve()
        assert openlbm.find_library().resolve() == expected_native
        if args.wheel:
            member = 'openlbm/' + expected_native.name
            with zipfile.ZipFile(args.wheel) as archive:
                assert sha256(archive.read(member)) == sha256(expected_native.read_bytes())
        else:
            prefix = args.conda_prefix.resolve()
            assert prefix == Path(sys.prefix).resolve()
            assert package.is_relative_to(prefix), package
            records = list((prefix / "conda-meta").glob("openlbm-*.json"))
            assert len(records) == 1, records
            record = json.loads(records[0].read_text(encoding="utf-8"))
            assert record["name"] == "openlbm" and record["version"] == args.expected_version
            assert expected_native.relative_to(prefix).as_posix() in record["files"], record["files"]
    else:
        print('SOURCE PROBE ONLY: no installed package/wheel/conda acceptance')
        expected_native = args.source_library.resolve()

    with tempfile.TemporaryDirectory(prefix='openlbm-release-smoke-') as tmp, DryLBM(truncation=7, nlev=5, num_threads=2, **kwargs) as model:
        tmp = Path(tmp)
        assert Path(model._core.path).resolve() == expected_native
        assert model.version == args.expected_version
        assert model.vertical_scheme == VerticalScheme.SIMMONS_BURRIDGE
        assert model.hdiff_momentum_mode == HdiffMomentumMode.SHIFTED
        native_loaded = runtime_paths()
        assert expected_native in native_loaded, expected_native
        new_omp = omp_libraries(native_loaded - preloaded)
        print('OpenMP modules after native load:', *sorted(map(str, omp_libraries(native_loaded))), sep='\n  ')
        # No silently substituted OpenMP runtime. Conda and wheel names/locations differ.
        # The actual multithreaded and ABI suite complements this tiny smoke.
        if args.conda_prefix:
            prefix = args.conda_prefix.resolve()
            expected_basename = 'vcomp140.dll' if sys.platform == 'win32' else 'libgomp.so.1'
            candidates = {p for p in omp_libraries(native_loaded) if p.name == expected_basename or (sys.platform.startswith('linux') and p.name.startswith('libgomp.so.1.'))}
            assert candidates and all(p.is_relative_to(prefix) for p in candidates), candidates
            assert omp_libraries(native_loaded) == candidates and len(candidates) == 1, (
                "Fresh conda process must load exactly one OpenMP runtime", omp_libraries(native_loaded)
            )
            print('Conda expected OpenMP runtime:', *map(str, candidates))
        elif args.wheel:
            candidates = {p for p in omp_libraries(native_loaded) if p.is_relative_to(package.parent) and (p.name.startswith('vcomp140') if sys.platform == 'win32' else p.name.startswith('libgomp-'))}
            assert candidates, 'Expected repaired wheel OpenMP runtime, found ' + repr(new_omp)
        lat, lon, sigma = model.lat, model.lon, model.sigma
        dlon = (lon - 120.0 + 180.0) % 360.0 - 180.0
        horizontal = np.exp(-0.5 * (lat[:, None] / 10.0) ** 2 - 0.5 * (dlon[None, :] / 25.0) ** 2)
        forcing = (2.0 / 86400.0) * np.sin(np.pi * sigma)[:, None, None] * horizontal[None, :, :]
        assert np.linalg.norm(forcing) > 0
        result = model.solve_steady(forcing_T=forcing, tol=1e-8, max_iter=300, restart=40)
        info = result['info']
        assert info.converged and info.rel_residual < 1e-8, info
        assert all(np.isfinite(result[field]).all() for field in ('u','v','T','ps','vor','div'))
        assert np.linalg.norm(result['T']) > 0
        print(f'Native solve relative residual={info.rel_residual:.6g}; nonzero temperature norm={np.linalg.norm(result["T"]):.6g}')

        # Require the advertised defaults. Never skip when xarray/ecCodes are missing.
        import eccodes
        import netCDF4
        import xarray
        print('Dependencies:', np.__version__, netCDF4.__version__, xarray.__version__, eccodes.codes_get_api_version())
        path_nc = tmp / 'basic_state.nc'
        path_grib = tmp / 'basic_state.grib2'
        model.to_netcdf(path_nc)
        ds = model.to_xarray()
        # Use an operator input with nonzero physical modes; compare after I/O reload, not identical rest-array shape only.
        x = np.random.default_rng(20261225).standard_normal(model.state_size)
        for block in range(3 * model.nlev + 1):
            x[block * model.nmodes] = 0.0
        ref = model.apply_operator(x)
        assert np.linalg.norm(ref) > 0

        def compare(reopened: DryLBM, rel_tol: float) -> None:
            assert reopened.vertical_scheme == model.vertical_scheme
            assert reopened.hdiff_momentum_mode == model.hdiff_momentum_mode
            np.testing.assert_allclose(reopened.sigma_half, model.sigma_half, atol=1e-15, rtol=0.0)
            y = reopened.apply_operator(x)
            err = float(np.linalg.norm(y - ref) / np.linalg.norm(ref))
            assert err < rel_tol, err
            print(f'Operator roundtrip relL2={err:.6g} < {rel_tol:g}')

        with DryLBM.from_netcdf(path_nc, **kwargs) as reopened:
            compare(reopened, 1e-12)
        with DryLBM.from_xarray(ds, **kwargs) as reopened:
            compare(reopened, 1e-12)
        with warnings.catch_warnings(record=True) as caught:
            warnings.simplefilter('always')
            model.to_grib(path_grib)
        assert any('GRIB2 output does not store' in str(w.message) for w in caught)
        with DryLBM.from_grib(path_grib, truncation=model.truncation, sigma_half=model.sigma_half, vertical_scheme=model.vertical_scheme, hdiff_momentum_mode=model.hdiff_momentum_mode, **kwargs) as reopened:
            compare(reopened, 1e-5)
        if args.conda_prefix:
            # Default dependencies may load another runtime after the first model load.
            # Validate the actual final process and conda ownership, not just filenames.
            final_omp = omp_libraries(runtime_paths())
            assert final_omp == candidates and len(final_omp) == 1, final_omp
            runtime = next(iter(final_omp))
            assert runtime.is_relative_to(prefix), runtime
            distribution = 'vcomp14' if sys.platform == 'win32' else 'libgomp'
            records = [json.loads(p.read_text(encoding='utf-8')) for p in (prefix/'conda-meta').glob(distribution+'-*.json')]
            owners = [r for r in records if r.get('name') == distribution and runtime.relative_to(prefix).as_posix() in r.get('files', [])]
            assert len(owners) == 1, (distribution, runtime, records)
            print('Final process exactly one package-owned OpenMP runtime:', runtime, owners[0]['version'])
        if args.source_library:
            # Negative documentation probe: the README's old low-level writer loses both physics modes.
            plain = tmp / 'readme_lowlevel.nc'
            openlbm.write_netcdf(plain, model.get_basic_state(), sigma=model.sigma, lat=model.lat, lon=model.lon)
            with DryLBM.from_netcdf(plain, **kwargs) as reopened:
                assert reopened.vertical_scheme == VerticalScheme.LEGACY_MIDPOINT
                assert reopened.hdiff_momentum_mode == HdiffMomentumMode.LEGACY
                print(f'Old README low-level NetCDF infers T{reopened.truncation} (original T{model.truncation}) and both legacy modes')
            with DryLBM.from_netcdf(plain, truncation=model.truncation, **kwargs) as reopened:
                err = float(np.linalg.norm(reopened.apply_operator(x) - ref) / np.linalg.norm(ref))
                print(f'Old README low-level NetCDF reload (explicit matching truncation) changes physics; operator relL2={err:.6g}')
    print('PASS', 'SOURCE API ONLY' if args.source_library else 'INSTALLED PACKAGE SMOKE')


if __name__ == '__main__':
    main()
