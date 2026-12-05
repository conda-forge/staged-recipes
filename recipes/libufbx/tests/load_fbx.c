#include <stdio.h>

#include "ufbx.h"

int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "usage: %s <file.fbx>\n", argv[0]);
        return 2;
    }

    /* Data symbols, read across the shared library boundary. */
    if (ufbx_source_version != UFBX_HEADER_VERSION) {
        fprintf(stderr, "library version %u does not match header version %u\n",
            (unsigned)ufbx_source_version, (unsigned)UFBX_HEADER_VERSION);
        return 1;
    }
    if (ufbx_element_type_size[UFBX_ELEMENT_NODE] != sizeof(ufbx_node)
        || ufbx_element_type_size[UFBX_ELEMENT_MESH] != sizeof(ufbx_mesh)) {
        fprintf(stderr, "struct sizes differ between the library and ufbx.h\n");
        return 1;
    }
    if (ufbx_identity_matrix.m00 != 1.0 || ufbx_identity_matrix.m01 != 0.0
        || ufbx_empty_string.length != 0
        || ufbx_axes_right_handed_y_up.up != UFBX_COORDINATE_AXIS_POSITIVE_Y) {
        fprintf(stderr, "unexpected values in ufbx data symbols\n");
        return 1;
    }

    ufbx_load_opts opts = { 0 };
    ufbx_error error;
    ufbx_scene *scene = ufbx_load_file(argv[1], &opts, &error);
    if (!scene) {
        char message[1024];
        ufbx_format_error(message, sizeof(message), &error);
        fprintf(stderr, "failed to load %s:\n%s\n", argv[1], message);
        return 1;
    }

    ufbx_node *cube = ufbx_find_node(scene, "pCube1");
    int ok = cube && cube->mesh && cube->mesh->num_vertices == 8 && cube->mesh->num_faces == 6;
    printf("%s: %zu nodes, %zu meshes, pCube1 %s\n", argv[1], scene->nodes.count,
        scene->meshes.count, ok ? "has 8 vertices and 6 faces" : "is missing or wrong");

    ufbx_free_scene(scene);
    return ok ? 0 : 1;
}
