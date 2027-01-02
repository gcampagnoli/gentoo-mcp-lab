/* Header e libreria della stessa versione, e un passo di simulazione. */
#include <mujoco/mujoco.h>
#include <stdio.h>

int main(void) {
    if (mj_version() != mjVERSION_HEADER) {
        fprintf(stderr, "header %d != libreria %d\n", mjVERSION_HEADER, mj_version());
        return 1;
    }
    char error[256] = "";
    mjSpec* spec = mj_parseXMLString(
        "<mujoco><worldbody><body><freejoint/><geom size='.1'/></body></worldbody></mujoco>",
        NULL, error, sizeof(error));
    mjModel* m = spec ? mj_compile(spec, NULL) : NULL;
    if (!m) {
        fprintf(stderr, "%s\n", error);
        return 1;
    }
    mjData* d = mj_makeData(m);
    mj_step(m, d);
    int ok = d->time > 0 && d->qvel[2] < 0;
    mj_deleteData(d);
    mj_deleteModel(m);
    mj_deleteSpec(spec);
    return ok ? 0 : 1;
}
