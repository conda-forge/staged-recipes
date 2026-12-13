"""Smoke test: record a short physics episode to an .rrd (Rerun C++ SDK + Arrow from
conda-forge), commit it, and read it back with the native reader (LZ4 from conda-forge).
"""
import os
import pathlib
import tempfile

import superdex.physics as sdp
import superdex.recorder as recorder
from superdex.recorder.reader import EpisodeReader

expect_fp64 = os.environ.get("SUPERDEX_PRECISION", "fp32").lower() in ("fp64", "double")
assert sdp.uses_double_precision() == expect_fp64

with tempfile.TemporaryDirectory() as tmp:
    sdp.initialize(num_worker_threads=0)
    try:
        scene = sdp.create_scene("conda-recorder-smoke")
        metadata = recorder.EpisodeMetadata(properties={"build": "conda-forge smoke"})
        episode = recorder.Recorder(recorder.RecorderConfig(pathlib.Path(tmp))).begin_episode(metadata)
        physics = recorder.PhysicsRecorder(episode, scene)
        for frame in range(5):
            if frame > 0:
                scene.step(0.01)
            physics.record(frame, scene.get_total_simulation_time())
        episode.commit_sync()
        path = pathlib.Path(episode.output_path)
        assert path.exists() and path.suffix == ".rrd", path
        print("rrd:", path.name, path.stat().st_size, "bytes")

        reading = EpisodeReader(path)
        assert reading.read_static_value("superdex.episode.schema_version") == "1.1"
        assert reading.read_static_value("superdex.episode.coordinate_space") == "FLU"
        frames = [s.timelines["frame"] for s in reading.component_samples(
            "superdex.physics.step_dt_sec", frames={1, 3})]
        assert frames == [1, 3], frames
        keys = [s.value[0] for s in reading.component_samples("superdex.episode.property_key")]
        assert keys == ["build"], keys
    finally:
        sdp.shutdown()
print("recorder smoke OK", "fp64" if expect_fp64 else "fp32")
