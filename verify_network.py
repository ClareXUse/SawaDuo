import asyncio,aiohttp
async def run():
 async with aiohttp.ClientSession(timeout=aiohttp.ClientTimeout(total=10)) as s:
  async with s.ws_connect('ws://127.0.0.1:19744/duo') as a:
   code=(await a.receive_json())[2]
   async with s.ws_connect('wss://sawa.seniorghser.cc/duo') as b:
    await b.send_str(code)
    assert (await b.receive_json())[0]=='hello'
    for sender,receiver in [(a,b),(b,a)]:
     p=['p',6.33,.1,-.19,1.6,0];await sender.send_json(p)
     while True:
      m=await asyncio.wait_for(receiver.receive_json(),5)
      if m[0]=='p':assert m==p;break
    print('public WSS bidirectional OK')
asyncio.run(run())
