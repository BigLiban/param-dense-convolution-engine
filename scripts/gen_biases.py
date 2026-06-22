ACC_W, DEPTH = 40, 16
mask = (1 << ACC_W) - 1
with open("bias.hex", "w") as f:
    for d in range(DEPTH):
        b = (d - 8) * 1000                       # example biases, some negative
        f.write(f"{b & mask:0{ACC_W//4}x}\n")
