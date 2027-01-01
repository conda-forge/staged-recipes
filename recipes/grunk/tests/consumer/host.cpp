// SPDX-FileCopyrightText: 2026 Jan Kleinert <jan.kleinert@dlr.de>
//
// SPDX-License-Identifier: MPL-2.0

#include <grunk/grunk.hpp>
#include <grunk/plugin.hpp>

#include <iostream>

int main()
{
    std::cout << "plugin dir: " << grunk::plugin::plugin_dir().string() << "\n";
    grunk::state grunk;
    grunk::PluginInfo const info = grunk::plugin::load(grunk, "conda_probe");
    auto env = grunk.create_env();
    env.eval("x = conda_probe.answer(21.)");
    double const x = env.get<double>("x");
    std::cout << info.name << " " << info.version << " -> " << x << "\n";
    return x == 42. ? 0 : 1;
}
