from flask import Flask, request, Response
import requests
import sys
import json

app = Flask(__name__)

@app.route('/', defaults={'path': ''}, methods=['GET', 'POST', 'PUT', 'DELETE', 'PATCH', 'OPTIONS'])
@app.route('/<path:path>', methods=['GET', 'POST', 'PUT', 'DELETE', 'PATCH', 'OPTIONS'])
def proxy(path):
    host_header = request.headers.get('Host', '')
    if not host_header:
        return Response("Missing Host header", status=400)
        
    # Copy headers for forwarding (remove content-length to let requests recalculate)
    headers = {key: value for key, value in request.headers if key.lower() not in ['host', 'content-length']}
    headers['Host'] = host_header
    
    # Point directly to the live domain. Since /etc/hosts is overridden, 
    # it maps to the correct IP while preserving correct SNI and SSL cert validation.
    url = f"https://{host_header}/{path}"
    if request.query_string:
        url += f"?{request.query_string.decode('utf-8')}"
        
    print(f"\n======================================== INTERCEPTED ========================================", file=sys.stderr)
    print(f"URL: {url}", file=sys.stderr)
    print(f"Method: {request.method}", file=sys.stderr)
    
    # Log incoming headers
    print("\n--- Headers ---", file=sys.stderr)
    for key, value in request.headers.items():
        print(f"{key}: {value}", file=sys.stderr)
        
    # Get request body and print it
    body_data = request.get_data()
    if body_data:
        print("\n--- Request Body ---", file=sys.stderr)
        
        # Save request body to shared volume file on host
        import time
        safe_path = path.replace(':', '_').replace('/', '_')
        filename = f"request_{int(time.time())}_{safe_path}.json"
        filepath = f"/certs/{filename}"
        
        try:
            parsed_json = json.loads(body_data.decode('utf-8'))
            print(json.dumps(parsed_json, indent=2, ensure_ascii=False)[:2000] + "\n...[truncated in console log]...", file=sys.stderr)
            with open(filepath, 'w', encoding='utf-8') as f:
                json.dump(parsed_json, f, indent=2, ensure_ascii=False)
            print(f"\n[SAVED TO FILE]: saved full request body to certs/{filename}", file=sys.stderr)
        except Exception:
            try:
                body_text = body_data.decode('utf-8')
                print(body_text[:2000], file=sys.stderr)
                with open(filepath.replace('.json', '.txt'), 'w', encoding='utf-8') as f:
                    f.write(body_text)
                print(f"\n[SAVED TO FILE]: saved full request body to certs/{filename.replace('.json', '.txt')}", file=sys.stderr)
            except Exception as ex:
                print(f"Failed to save request body: {ex}", file=sys.stderr)
    else:
        print("\n--- Request Body --- \n[Empty Body]", file=sys.stderr)
        
    print("=============================================================================================\n", file=sys.stderr)
    
    # Forward the request to the live server
    try:
        resp = requests.request(
            method=request.method,
            url=url,
            headers=headers,
            data=body_data,
            cookies=request.cookies,
            allow_redirects=False,
            verify=True  # SSL validation succeeds because we're using correct domain names
        )
    except Exception as e:
        print(f"[Proxy Forwarding Error]: {e}", file=sys.stderr)
        return Response(f"Proxy forwarding error: {e}", status=502)
        
    # Reconstruct headers to return to the client
    excluded_headers = ['content-encoding', 'content-length', 'transfer-encoding', 'connection']
    resp_headers = [
        (name, value) for name, value in resp.raw.headers.items()
        if name.lower() not in excluded_headers
    ]
    
    return Response(resp.content, resp.status_code, resp_headers)

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=443, ssl_context=('/certs/server.crt', '/certs/server.key'))
