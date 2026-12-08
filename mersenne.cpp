#include <stdio.h>
#include <inttypes.h>

#define N 624
#define M 397
#define MATRIX_A 0x9908b0df
#define UPPER_MASK 0x80000000
#define LOWER_MASK 0x7FFFFFFF
#define TEMPER_MASK_B 0x9d2c5680
#define TEMPER_MASK_C 0xefc60000

typedef uint64_t u64;
typedef uint32_t u32;
typedef uint16_t u16;

char nature[25][10] = {
    "Hardy",
    "Lonely",
    "Brave",
    "Adamant",
    "Naughty",
    "Bold",
    "Docile",
    "Relaxed",
    "Impish",
    "Lax",
    "Timid",
    "Hasty",
    "Serious",
    "Jolly",
    "Naive",
    "Modest",
    "Mild",
    "Quiet",
    "Bashful",
    "Rash",
    "Calm",
    "Gentle",
    "Sassy",
    "Careful",
    "Quirky"
};

struct MersenneTwister {
    int idx;
    u32 arr[N];
    void init(u32 seed) {
        arr[0] = seed;
        for (idx = 1; idx < N; idx++) {
            arr[idx] = 0x6C078965*(arr[idx-1]^ (arr[idx-1]>>30)) + idx;
        }
        idx = 0;
    }
    void setState(int idx_, u32* arr_) {
        idx = idx_;
        for (int i=0; i<N; i++) {
            arr[i] = arr_[i];
        }
    }
    u32 roll() {
        u16 kk = (idx < N-1) ? (idx+1) : 0;
        u16 jj = (idx < N-M) ? (idx+M) : (idx+M-N);
        u32 y = (arr[idx] & UPPER_MASK) | (arr[kk] & LOWER_MASK);
        arr[idx] = arr[jj] ^ (y >> 1) ^ ((y & 0x1) ? MATRIX_A : 0);

        y = arr[idx];
        y ^= (y >> 11);
        y ^= (y << 7) & TEMPER_MASK_B;
        y ^= (y << 15) & TEMPER_MASK_C;
        y ^= (y >> 18);

        idx = kk;

        return y;
    }
};

char stat[5][10] = {
    "Atk", "Def", "Speed", "SpAtk", "SpDef"
};

void printPkmn(int nat, int* ivarr) {
    printf("%s", nature[nat]);
    printf(" HP %d", ivarr[0]);
    for (int i=0; i<5; i++) {
        printf(" %s %d", stat[i], ivarr[i+1]);
        int mod = 0;
        if (i == nat / 5){
            mod++;
        }
        if (i == nat % 5) {
            mod--;
        }
        if (mod == 1) {
            printf("+");
        } else if (mod == -1) {
            printf("-");
        }
    }
    printf("\n");
}

int main() {
    int idx;
    u32 s[N];
    scanf(" %d", &idx);
    for (int i=0; i<N; i++) {
        scanf(" %08x", &s[i]);
    }
    MersenneTwister mt;
    mt.setState(idx, s);
    int ivs[6];
    int perm[6] = {0, 1, 2, 5, 4, 3};
    u32 mtvals[8];
    for (int i=0; i<8; i++) {
        mtvals[i] = mt.roll();
    }
    for (int i=0; i<200; i++) {
        printf("%d: ", i);
        for (int j=0; j<6; j++) {
            ivs[perm[j]] = mtvals[(i+j) % 8] >> 27; 
        }
        int nat = (25ULL*mtvals[(i+7)%8]) >> 32;
        printPkmn(nat, ivs);
        mtvals[i % 8] = mt.roll();
    }
    mt.roll();
    mt.init(0x64b22310);
    printf("%08x\n", mt.arr[1]);
    return 0;
}