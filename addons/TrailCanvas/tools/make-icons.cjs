// Original geometric artwork. Supersampled coverage, no borrowed bitmap assets.
const fs=require('node:fs'),path=require('node:path'),zlib=require('node:zlib');
const root=path.resolve('addon/TrailCanvas/Media');fs.mkdirSync(root,{recursive:true});
function polygon(p,x,y){let inside=false;for(let i=0,j=p.length-1;i<p.length;j=i++)if((p[i][1]>y)!==(p[j][1]>y)&&x<(p[j][0]-p[i][0])*(y-p[i][1])/(p[j][1]-p[i][1])+p[i][0])inside=!inside;return inside;}
const gold=[255,204,104,255],dark=[39,29,14,255],light=[255,239,191,255];
function paint(name,x,y){
 if(name==='Arrow'){
  if(!polygon([[.5,.035],[.93,.91],[.5,.75],[.07,.91]],x,y))return null;
  if(polygon([[.5,.15],[.79,.77],[.5,.65],[.21,.77]],x,y))return x<.5?light:gold;
  return dark;
 }
 if(name==='Destination'){
  const d=Math.abs(x-.5)+Math.abs(y-.5);if(d>.46)return null;
  return d>.36?dark:d>.29?light:d<.12?light:gold;
 }
 const r=Math.hypot(x-.5,y-.5);if(r>.45)return null;
 return r>.36?dark:r>.25?gold:dark;
}
function crc32(buffer){let n=0xffffffff;for(const byte of buffer){n^=byte;for(let k=0;k<8;k++)n=(n>>>1)^((n&1)?0xedb88320:0);}return (n^0xffffffff)>>>0;}
function chunk(type,data){const t=Buffer.from(type),head=Buffer.alloc(4),crc=Buffer.alloc(4);head.writeUInt32BE(data.length);crc.writeUInt32BE(crc32(Buffer.concat([t,data])));return Buffer.concat([head,t,data,crc]);}
function png(size,pixels){const h=Buffer.alloc(13);h.writeUInt32BE(size,0);h.writeUInt32BE(size,4);h[8]=8;h[9]=6;const rows=[];for(let y=0;y<size;y++)rows.push(Buffer.from([0]),pixels.subarray(y*size*4,(y+1)*size*4));return Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',h),chunk('IDAT',zlib.deflateSync(Buffer.concat(rows))),chunk('IEND',Buffer.alloc(0))]);}
for(const [name,size] of [['Arrow',256],['Destination',128],['Handle',64]]){
 const rgba=Buffer.alloc(size*size*4),bgra=Buffer.alloc(size*size*4);
 for(let y=0;y<size;y++)for(let x=0;x<size;x++){
  let r=0,g=0,b=0,count=0;
  for(let sy=0;sy<4;sy++)for(let sx=0;sx<4;sx++){const c=paint(name,(x+(sx+.5)/4)/size,(y+(sy+.5)/4)/size);if(c){r+=c[0];g+=c[1];b+=c[2];count++;}}
  const i=4*(y*size+x),c=count?[Math.round(r/count),Math.round(g/count),Math.round(b/count),Math.round(count*255/16)]:[255,204,104,0];
  rgba.set(c,i);bgra.set([c[2],c[1],c[0],c[3]],i);
 }
 const header=Buffer.alloc(18);header[2]=2;header.writeUInt16LE(size,12);header.writeUInt16LE(size,14);header[16]=32;header[17]=0x28;
 fs.writeFileSync(path.join(root,name+'.tga'),Buffer.concat([header,bgra]));
 fs.mkdirSync('qa/icons',{recursive:true});fs.writeFileSync('qa/icons/'+name+'.png',png(size,rgba));
 console.log(`${name}: ${size}x${size} RGBA, 4x4 antialiasing`);
}
