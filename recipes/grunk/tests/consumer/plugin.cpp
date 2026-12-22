// SPDX-FileCopyrightText: 2026 Jan Kleinert <jan.kleinert@dlr.de>
//
// SPDX-License-Identifier: MPL-2.0

#include <grunk/dynamic.hpp>
#include <grunk/plugin.hpp>

namespace {

void register_conda_probe(grunk::state& state, grunk::PluginInfo const& info)
{
    auto ns = state.begin_plugin(info);
    ns.register_function("answer", [](double x) { return 2. * x; });
}

} // anonymous namespace

GRUNK_PLUGIN_INFO("conda_probe", "1.0.0")
GRUNK_PLUGIN_REGISTER(register_conda_probe)
