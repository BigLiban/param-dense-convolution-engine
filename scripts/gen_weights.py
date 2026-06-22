K, DATA_W, DEPTH = 9, 16, 16
mask = (1 << DATA_W) - 1
with open("weights.hex", "w") as f:
    for d in range(DEPTH):
        word = 0
        for i in range(K):
            w = (d*K + i) - 20                 # example weights, some negative
            word |= (w & mask) << (i*DATA_W)   # weight i -> bits [i*DATA_W +: DATA_W]
        f.write(f"{word:0{K*DATA_W//4}x}\n")
