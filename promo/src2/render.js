const {chromium}=require('playwright');const {spawn}=require('child_process');
const mode=process.argv[2];
(async()=>{
 const b=await chromium.launch();const pg=await b.newPage({viewport:{width:1080,height:1920}});
 await pg.goto('file://'+__dirname+'/reel2.html');await pg.waitForFunction('window.READY');await pg.waitForTimeout(300);
 if(mode==='stills'){
   const ts=process.argv.slice(3).map(Number);
   for(const t of ts){await pg.evaluate(async t=>await render(t),t);await pg.screenshot({path:`still_${t}.jpg`,type:'jpeg',quality:80});}
 } else {
   const fps=30,dur=33,N=fps*dur;
   const ff=spawn('ffmpeg',['-y','-loglevel','error','-f','image2pipe','-framerate',''+fps,'-c:v','mjpeg','-i','-','-i','mix.wav','-c:v','libx264','-preset','slow','-crf','18','-pix_fmt','yuv420p','-profile:v','high','-c:a','aac','-b:a','192k','-shortest','-movflags','+faststart','out.mp4'],{stdio:['pipe','inherit','inherit']});
   for(let i=0;i<N;i++){await pg.evaluate(async t=>await render(t),i/fps);const buf=await pg.screenshot({type:'jpeg',quality:93});if(!ff.stdin.write(buf))await new Promise(r=>ff.stdin.once('drain',r));if(i%60==0)console.log('frame',i);}
   ff.stdin.end();await new Promise(r=>ff.on('close',r));
 }
 await b.close();
})();
