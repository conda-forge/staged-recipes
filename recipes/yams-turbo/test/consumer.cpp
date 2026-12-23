// A rotor in an annulus, solved through yams::api, and the stream tube of its
// mid stream line: meridionalapi.h and streamtube.h, no VTK.
#include <meridionalapi.h>
#include <streamtube.h>

#include <cstdio>
#include <exception>
#include <numbers>

int main()
try
{
    using yams::api::Curve2d;
    constexpr double deg = std::numbers::pi / 180.;
    auto straight = [](double z1, double r1, double z2, double r2) { return Curve2d{{{z1, r1}, {z2, r2}}, {0., 0., 1., 1.}, 1}; };

    yams::api::Problem pb;
    pb.hub = straight(0., 0.5, 1., 0.5);
    pb.shroud = straight(0., 1.0, 1., 1.0);
    pb.rows.push_back({
        .name = "R1",
        .z_le = 0.4,
        .z_te = 0.6,
        .rpm = 500.,
        .blade_count = 20,
        .metal_angle = [deg](double m, double) { return ((1 - m) * -50. + m * -20.) * deg; },
    });
    pb.inlet.vm_mean = 30.;
    pb.inlet.blockage = 0.02;  // since 0.2.2
    pb.options.n_stations = 21;

    const auto res = yams::api::solve(pb);
    std::printf("yams::api: %s in %zu iterations\n", yams::api::to_string(res.status), res.iterations);
    if (res.status != yams::api::Status::Converged)
        return 1;

    const auto tube = yams::api::stream_tube(pb, res, pb.options.n_streams / 2);
    std::printf("stream tube %zu: %zu stations, %.3f kg/s\n", tube.stream_line, tube.stations.size(), tube.mass_flow);
    return tube.stations.size() >= 2 && tube.mass_flow > 0. ? 0 : 1;
}
catch (const std::exception &e)
{
    std::printf("yams::api: %s\n", e.what());
    return 1;
}
