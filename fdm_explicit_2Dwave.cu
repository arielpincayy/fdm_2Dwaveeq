#include <iostream>
#include <cmath>
#include <fstream>

#define DELTA 1e-6f

using namespace std;

/*__device__ float u(float x, float y, float t){
    return sinf(M_PI*x)*sinf(M_PI*y)*cosf(sqrtf(2.0f)*M_PI*t);
}

__device__ float u(float x, float y, float t){
    float sigma = 0.5f;
    return expf(-((x-1.5f)*(x-1.5f) + (y-1.5f)*(y-1.5f)) / (2*sigma*sigma)) * cosf(M_PI*t);
}*/

__device__ float u(float x, float y, float t){
    (void) t;
    float sigma = 0.1f;
    if(x>1.2 && x<1.8 && y>1.2 && y<1.8){
        return expf(-((x-1.5f)*(x-1.5f) + (y-1.5f)*(y-1.5f)) / (2*sigma*sigma)) * cosf(M_PI*t);
    }
    return 0.0f;
}

/*__device__ float f(float x, float y, float t){
    return 0.0f*x*y*t;
}

__device__ float f(float x, float y, float t){
    float c = 0.5;
    float sigma = 0.5f;
    float u = expf(-((x-1.5f)*(x-1.5f) + (y-1.5f)*(y-1.5f)) / (2*sigma*sigma)) * cosf(M_PI*t);
    
    float d2udx2 = ((x-1.5f)*(x-1.5f) - sigma*sigma) / (sigma*sigma*sigma*sigma) * u;
    float d2udy2 = ((y-1.5f)*(y-1.5f) - sigma*sigma) / (sigma*sigma*sigma*sigma) * u;
    float d2udt2 = -M_PI*M_PI * u;
    
    return d2udt2 - c*c*(d2udx2 + d2udy2);
}*/

__device__ float f(float x, float y, float t){
    (void)x; (void)y; (void)t;
    return 0.0f;
}

__global__ void initial(float *df, float *u0, int n, int m, float h, float k, float delta_t, float rx, float ry, float li, float lj){
    int idx = blockDim.x*blockIdx.x + threadIdx.x;
    int idy = blockDim.y*blockIdx.y + threadIdx.y;

    if (idx >= m || idy >= n) return;


    float x = h*idx;
    float y = k*idy;

    if(idx==m-1) x = li;
    if(idy==n-1) y = lj;

    float u0_;
    if (idx == 0 || idx == m-1 || idy == 0 || idy == n-1) {
        u0[idy*m + idx] = 0.0f;
        df[idy*m + idx] = 0.0f;
        return;
    }
    
    u0_ = u(x, y, 0);
    u0[idy*m + idx] = u0_;
    df[idy*m + idx] = (u(x, y, DELTA) - u0_)/DELTA;
}


__global__ void iter_first(float *df, float *u0, float *u1, int n, int m, float h, float k, 
                          float delta_t, float rx, float ry, float li, float lj){
    int idx = blockDim.x * blockIdx.x + threadIdx.x;
    int idy = blockDim.y * blockIdx.y + threadIdx.y;

    if (idx >= m || idy >= n) return;

    float x = h * idx;
    float y = k * idy;

    if(idx == m-1) x = li;
    if(idy == n-1) y = lj;

    if (idx == 0 || idx == m-1 || idy == 0 || idy == n-1) {
        u1[idy*m + idx] = 0.0f;
        return;
    }

    float left = u0[idy*m + (idx-1)];
    float right = u0[idy*m + (idx+1)]; 
    float down = u0[(idy-1)*m + idx];
    float up = u0[(idy+1)*m + idx];
    float center = u0[idy*m + idx];

    u1[idy*m + idx] = center 
                    + delta_t * df[idy*m + idx]
                    + 0.5f * (rx * (left + right) + ry * (down + up) - 2.0f * (rx + ry) * center)
                    + 0.5f * delta_t * delta_t * f(x, y, delta_t);
}

__global__ void fdm(float *u0, float *u1, float *u2, int n, int m, float h, float k, 
                   float delta_t, float rx, float ry, float t, float li, float lj){
    int idx = blockDim.x * blockIdx.x + threadIdx.x;
    int idy = blockDim.y * blockIdx.y + threadIdx.y;

    if (idx >= m || idy >= n) return;

    float x = h * idx;
    float y = k * idy;

    if(idx == m-1) x = li;
    if(idy == n-1) y = lj;

    if (idx == 0 || idx == m-1 || idy == 0 || idy == n-1) {
        u2[idy*m + idx] = 0.0f;
        return;
    }

    float left = u1[idy*m + (idx-1)];
    float right = u1[idy*m + (idx+1)];
    float down = u1[(idy-1)*m + idx];
    float up = u1[(idy+1)*m + idx];
    float center = u1[idy*m + idx];

    u2[idy*m + idx] = -2.0f * (rx + ry - 1.0f) * center
                    + rx * (left + right)
                    + ry * (down + up)
                    - u0[idy*m + idx]
                    + delta_t * delta_t * f(x, y, t);
}


int main(int argc, char *argv[]){

    system("mkdir -p steps;rm steps/*");

    int n, m, graph_step;
    float c, delta_t, t_end, rx, ry, h, k, li, lj;

    t_end = atof(argv[1]);
    graph_step = atoi(argv[2]);

    c = 0.9;
    li = 3.0;
    lj = 3.0;
    delta_t = 0.001;
    n = 900;
    m = 900;

    h = (float)lj/(float)(m - 1);
    k = (float)li/(float)(n - 1);
    rx = pow((c * delta_t/h), 2);
    ry = pow((c * delta_t/k), 2);

    float CFL_x = c * delta_t / h;
    float CFL_y = c * delta_t / k;
    
    printf("CFL = %.4f\n", CFL_x+CFL_y);
    if (CFL_x + CFL_y > 1.0f) {
        cout << "WARNING: CFL condition violated. Unstable simulation\n" << '\n';
    }

    float *df, *mesh, *old_mesh, *new_mesh, *host_mesh;

    cudaMalloc((void**) &df, n*m*sizeof(float));
    cudaMalloc((void**) &mesh, n*m*sizeof(float));
    cudaMalloc((void**) &old_mesh, n*m*sizeof(float));
    cudaMalloc((void**) &new_mesh, n*m*sizeof(float));

    host_mesh = new float[n*m];

    dim3 threads(16,16);
    dim3 blocks((m+15)/16, (n+15)/16);

    initial<<<blocks, threads>>>(df, old_mesh, n, m, h, k, delta_t, rx, ry, li, lj);
    iter_first<<<blocks, threads>>>(df, old_mesh, mesh, n, m, h, k, delta_t, rx, ry, li, lj);
    cudaMemcpy(host_mesh, mesh, sizeof(float)*n*m, cudaMemcpyDeviceToHost);
    cudaDeviceSynchronize();

    ofstream file("steps/step_1.txt");

    if (!file) {
        cerr << "Open file error." << '\n';
        exit(1);
    }

    for (int i = 0; i < n; i++) {
        for (int j = 0; j < m; j++) {
            file << host_mesh[i*m + j] << " ";
        }
        file << endl;
    }

    file.close();

    float* temp;
    int steps = (int) floor(t_end / delta_t);
    for(int t=2; t<=steps; t++){
        fdm<<<blocks, threads>>>(old_mesh, mesh, new_mesh, n, m, h, k, delta_t, rx, ry, t<steps?t*delta_t:t_end, li, lj);

        temp = old_mesh;
        old_mesh = mesh;
        mesh = new_mesh;
        new_mesh = temp;

        if(t%graph_step != 0) continue;
        cudaDeviceSynchronize();
        cudaMemcpy(host_mesh, mesh, sizeof(float)*n*m, cudaMemcpyDeviceToHost);

        ofstream file(("steps/step_" + to_string(t) + ".txt").c_str());

        if (!file) {
            cout << "Open file error." << '\n';
            return 1;
        }
    
        for (int i = 0; i < n; i++) {
            for (int j = 0; j < m; j++) {
                file << host_mesh[i*m + j] << " ";
            }
            file << '\n';
        }
    
        file.close();
    }


    cudaFree(mesh);
    cudaFree(new_mesh);
    cudaFree(old_mesh);
    cudaFree(df);

    delete[] host_mesh;

    return 0;
}

