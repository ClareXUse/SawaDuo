extends SceneTree
func _initialize():
 var crypto=Crypto.new()
 var key=CryptoKey.new()
 if not FileAccess.file_exists("../private/content.pem"):
  key=crypto.generate_rsa(3072)
  assert(key.save("../private/content.pem")==OK)
 else:
  assert(key.load("../private/content.pem")==OK)
 var pub=FileAccess.open("../tools/pub.txt",FileAccess.WRITE)
 pub.store_string(key.save_to_string(true));pub.close()
 if FileAccess.file_exists("../updates/content.zip"):
  var payload=FileAccess.get_file_as_bytes("../updates/content.zip")
  var hc=HashingContext.new()
  hc.start(HashingContext.HASH_SHA256);hc.update(payload)
  var sig=crypto.sign(HashingContext.HASH_SHA256,hc.finish(),key)
  var out=FileAccess.open("../updates/content.json",FileAccess.WRITE)
  out.store_string(JSON.stringify({"zip":Marshalls.raw_to_base64(payload),"sig":Marshalls.raw_to_base64(sig)}))
  out.close()
 quit()

