DATA_W, K = 16, 9
ACC_W, CI, CO = 40, 1, 1

def pack(weights):
    w = 0
    for i, v in enumerate(weights):
        w |= (v & ((1 << DATA_W) - 1)) << (DATA_W * i)   # weight[0] in low bits
    return w

with open("weights.hex", "w") as f:                      # DEPTH = CI*CO kernels
    for d in range(CI * CO):
        f.write(f"{pack([1]*K):0{K*DATA_W//4}x}\n")

with open("bias.hex", "w") as f:                          # DEPTH = CO biases
    for d in range(CO):
        f.write(f"{0 & ((1<<ACC_W)-1):0{ACC_W//4}x}\n")
