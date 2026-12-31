import json
import sys


def read_json(path):
    with open(path, "r", encoding="utf-8") as handle:
        return json.load(handle)


def write_json(path, data):
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        json.dump(data, handle, indent=2, ensure_ascii=False)
        handle.write("\n")


def merge(base, override):
    if isinstance(base, dict) and isinstance(override, dict):
        result = dict(base)
        for key, value in override.items():
            if key in result:
                result[key] = merge(result[key], value)
            else:
                result[key] = value
        return result
    return override


def commit(path, tag):
    data = read_json(path)
    entries = data if isinstance(data, list) else [data]
    for entry in entries:
        if entry.get("tag") == tag and entry.get("commit"):
            print(entry["commit"])
            return 0
    sys.stderr.write(f"No VS Code commit for tag {tag} in {path}\n")
    return 1


def merge_product(destination, overrides_path, vscodium_product_path):
    product = read_json(destination)
    product = merge(product, read_json(overrides_path))
    product = merge(product, read_json(vscodium_product_path))

    vsix = {
        "ms-vscode.js-debug": ".conda-vsix/ms-vscode.js-debug.1.140.0.vsix",
        "ms-vscode.js-debug-companion": ".conda-vsix/ms-vscode.js-debug-companion.1.1.3.vsix",
        "ms-vscode.vscode-js-profile-table": ".conda-vsix/ms-vscode.vscode-js-profile-table.1.0.11.vsix",
    }
    for extension in product.get("builtInExtensions", []):
        name = extension.get("name")
        if name in vsix:
            extension["vsix"] = vsix[name]

    write_json(destination, product)
    return 0


def set_version(path, version):
    package = read_json(path)
    package["version"] = version
    write_json(path, package)
    return 0


def main():
    command = sys.argv[1]
    if command == "commit":
        return commit(sys.argv[2], sys.argv[3])
    if command == "merge-product":
        return merge_product(sys.argv[2], sys.argv[3], sys.argv[4])
    if command == "set-version":
        return set_version(sys.argv[2], sys.argv[3])
    sys.stderr.write(f"Unknown command: {command}\n")
    return 1


if __name__ == "__main__":
    sys.exit(main())
