RWStructuredBuffer<int> output;

[shader("compute")]
[numthreads(4, 1, 1)]
void computeMain(uint3 tid : SV_DispatchThreadID)
{
    output[tid.x] = int(tid.x) * 2;
}
