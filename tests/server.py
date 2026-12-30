from http.server import HTTPServer, BaseHTTPRequestHandler
import json,base64,datetime,os,pathlib
def f(x):return pathlib.Path(x)
def data(path):return json.loads(f(path).read_text())
class Server(BaseHTTPRequestHandler):
 def reply(self,obj,status=200):
  b=json.dumps(obj).encode()
  self.send_response(status);self.send_header('Content-Type','application/json');self.send_header('Content-Length',str(len(b)));self.end_headers();self.wfile.write(b)
 def do_GET(self):
  if self.headers.get('Authorization')!='Bearer github_pat_dummy':return self.reply({},401)
  if '/commits?' in self.path:
   time=datetime.datetime.now(datetime.timezone.utc)-datetime.timedelta(seconds=(4000 if f('stale').exists() else 1))
   return self.reply([dict(sha='a'*40,commit=dict(committer=dict(date=time.strftime('%Y-%m-%dT%H:%M:%SZ'))))])
  if 'contents/' in self.path:
   name='profiles.json' if 'profiles.json' in self.path else 'request.json' if 'request.json' in self.path else 'result.json'
   raw=f(name).read_bytes()
   import hashlib
   return self.reply(dict(type='file',encoding='base64',sha=hashlib.sha256(raw).hexdigest(),size=len(raw),content=base64.b64encode(raw).decode()))
  return self.reply(dict(private=True,visibility='public' if f('public').exists() else 'private',id=123,full_name='example/Private',default_branch='main'))
 def do_PUT(self):
  b=json.loads(self.rfile.read(int(self.headers['Content-Length'])))
  assert b['branch']=='dot-results-v5' and self.path.endswith('/contents/dot/result.json')
  if f('forbidden').exists():return self.reply(dict(message='Resource not accessible by personal access token'),403)
  if f('limit').exists():return self.reply(dict(message='API rate limit exceeded'),403)
  raw=base64.b64decode(b['content'])
  assert b'SECRET_TEST' not in raw and b'github_pat' not in raw
  f('result.json').write_bytes(raw)
  return self.reply(dict(content=dict(sha='new')),201)
HTTPServer(('127.0.0.1',18670),Server).serve_forever()
