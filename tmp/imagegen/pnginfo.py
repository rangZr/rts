import struct
p='output/imagegen/tree_spirit_base.png'
b=open(p,'rb').read(40)
print('w,h,depth,color',struct.unpack('>IIBB',b[16:26]))
