import sys
M=0xFFFFFFFF
def s32(x): x&=M; return x-(1<<32) if x>>31 else x
def sx(v,b): v&=(1<<b)-1; return v-(1<<b) if v>>(b-1) else v
def run(words, maxsteps=5000):
    r=[0]*32; mem=bytearray(1024); pc=0; n=0
    while pc//4 < len(words) and n<maxsteps:
        i=words[pc//4]; n+=1
        op=i&0x7f; rd=(i>>7)&31; f3=(i>>12)&7; a=(i>>15)&31; b=(i>>20)&31; f7=i>>25
        A=r[a]; B=r[b]; npc=pc+4; w=None
        immI=sx(i>>20,12); immS=sx(((i>>25)<<5)|((i>>7)&31),12)
        immB=sx(((i>>31)<<12)|(((i>>7)&1)<<11)|(((i>>25)&63)<<5)|(((i>>8)&15)<<1),13)
        immU=i&0xFFFFF000
        immJ=sx(((i>>31)<<20)|(((i>>12)&255)<<12)|(((i>>20)&1)<<11)|(((i>>21)&1023)<<1),21)
        if op==0x33:
            sh=B&31
            w={0:(A-B if f7==32 else A+B),1:A<<sh,2:int(s32(A)<s32(B)),3:int(A<B),4:A^B,
               5:(s32(A)>>sh if f7==32 else A>>sh),6:A|B,7:A&B}[f3]
        elif op==0x13:
            sh=immI&31; im=immI&M
            w={0:A+im,1:A<<sh,2:int(s32(A)<s32(im)),3:int(A<im),4:A^im,
               5:(s32(A)>>sh if f7==32 else A>>sh),6:A|im,7:A&im}[f3]
        elif op==0x03:
            ad=(A+immI)&M
            if f3==0: w=sx(mem[ad],8)
            elif f3==1: w=sx(mem[ad]|mem[ad+1]<<8,16)
            elif f3==2: w=int.from_bytes(mem[ad:ad+4],'little')
            elif f3==4: w=mem[ad]
            elif f3==5: w=mem[ad]|mem[ad+1]<<8
        elif op==0x23:
            ad=(A+immS)&M; nb={0:1,1:2,2:4}[f3]
            mem[ad:ad+nb]=(B&((1<<8*nb)-1)).to_bytes(nb,'little')
        elif op==0x63:
            t={0:A==B,1:A!=B,4:s32(A)<s32(B),5:s32(A)>=s32(B),6:A<B,7:A>=B}[f3]
            if t: npc=pc+immB
        elif op==0x37: w=immU
        elif op==0x17: w=pc+immU
        elif op==0x6f: w=pc+4; npc=pc+immJ
        elif op==0x67: w=pc+4; npc=(A+immI)&~1
        if w is not None and rd!=0: r[rd]=w&M
        pc=npc&M
    return r,mem
if __name__=='__main__':
    words=[int(l,16) for l in open(sys.argv[1]) if l.strip()]
    r,mem=run(words)
    for k in range(1,32): print('R',k,'%08x'%r[k])
    for k in range(64): print('M',k,'%08x'%int.from_bytes(mem[4*k:4*k+4],'little'))
