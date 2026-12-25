#!/usr/bin/env python3
import os
import sys
import argparse
import mimetypes
import time
import json
import requests
from dotenv import load_dotenv

# Try loading env from standard locations
load_dotenv()
load_dotenv(os.path.expanduser("~/.env"))

DEFAULT_PROMPT = """
Aşağıdaki ses kaydını (telefon görüşmesini) dinleyerek Türkçe olarak detaylı bir şekilde transkribe et ve ardından toplantı notları/özeti çıkar.

Transkripsiyon formatı şu şekilde olmalıdır:
- Konuşmacıları net bir şekilde ayırt etmeye çalış (örn. "Konuşmacı 1", "Konuşmacı 2" ya da isimlerini çıkarabiliyorsan "Mehmet", "Roy" vb.).
- Konuşmaları kelimesi kelimesine (verbatim) aktar.

Toplantı Notları/Özeti ise şu bölümleri içermelidir:
1. Toplantı Bilgileri (Varsa Tarih, Konu, Katılımcılar)
2. Mevcut Durum / Arka Plan
3. Konuşulan Temel Konular ve Çözüm Önerileri (teknik detaylar ve alternatifler dahil)
4. Varsa Bütçe, Fiyatlandırma ve Zamanlama detayları
5. Sonraki Adımlar / Yapılacak İşler

Sonucu temiz, okunaklı, profesyonel ve GitHub tarzı Markdown formatında yaz.
"""

def get_api_key(args_key=None):
    if args_key:
        return args_key
    
    key = os.environ.get("GEMINI_API_KEY")
    if key:
        return key
        
    return None

def upload_file_resumable(file_path, api_key):
    file_size = os.path.getsize(file_path)
    mime_type, _ = mimetypes.guess_type(file_path)
    if not mime_type:
        # Fallback MIME types for audio
        ext = os.path.splitext(file_path)[1].lower()
        if ext == '.mp3':
            mime_type = 'audio/mp3'
        elif ext == '.m4a':
            mime_type = 'audio/m4a'
        elif ext == '.wav':
            mime_type = 'audio/wav'
        elif ext == '.aac':
            mime_type = 'audio/aac'
        elif ext == '.ogg':
            mime_type = 'audio/ogg'
        elif ext == '.flac':
            mime_type = 'audio/flac'
        elif ext == '.webm':
            mime_type = 'audio/webm'
        else:
            mime_type = 'application/octet-stream'

    display_name = os.path.basename(file_path)
    
    print(f"[*] Resumable upload başlatılıyor: {display_name} ({file_size / 1024 / 1024:.2f} MB)")
    
    # Step 1: Start resumable session
    init_url = f"https://generativelanguage.googleapis.com/upload/v1beta/files?key={api_key}"
    headers = {
        "X-Goog-Upload-Protocol": "resumable",
        "X-Goog-Upload-Command": "start",
        "X-Goog-Upload-Header-Content-Length": str(file_size),
        "X-Goog-Upload-Header-Content-Type": mime_type,
        "Content-Type": "application/json"
    }
    metadata = {
        "file": {
            "displayName": display_name
        }
    }
    
    response = requests.post(init_url, headers=headers, json=metadata)
    if response.status_code != 200:
        raise Exception(f"Upload başlatılamadı (HTTP {response.status_code}): {response.text}")
        
    upload_url = response.headers.get("X-Goog-Upload-URL")
    if not upload_url:
        raise Exception("Upload URL'i alınamadı.")
        
    # Step 2: Upload the actual content
    upload_headers = {
        "X-Goog-Upload-Offset": "0",
        "X-Goog-Upload-Command": "upload, finalize",
        "Content-Length": str(file_size),
        "Content-Type": mime_type
    }
    
    print("[*] Dosya yükleniyor...")
    with open(file_path, "rb") as f:
        file_data = f.read()
        
    upload_response = requests.put(upload_url, headers=upload_headers, data=file_data)
    if upload_response.status_code != 200:
        raise Exception(f"Dosya yükleme başarısız (HTTP {upload_response.status_code}): {upload_response.text}")
    
    file_info = upload_response.json()
    print(f"[+] Dosya başarıyla yüklendi. Dosya adı: {file_info.get('file', {}).get('name')}")
    return file_info.get('file', file_info)

def wait_for_file_active(file_name, api_key):
    url = f"https://generativelanguage.googleapis.com/v1beta/{file_name}?key={api_key}"
    print("[*] Gemini dosyayı işliyor...")
    start_time = time.time()
    while True:
        response = requests.get(url)
        response.raise_for_status()
        info = response.json()
        state = info.get("state")
        if state == "ACTIVE":
            print(f"[+] Dosya aktif. İşleme süresi: {time.time() - start_time:.1f} saniye.")
            return info
        elif state == "FAILED":
            raise Exception("Gemini dosya işleme hatası (FAILED).")
        else:
            time.sleep(2)

def generate_transcript(file_uri, mime_type, prompt, api_key, model="gemini-2.5-flash"):
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={api_key}"
    headers = {
        "Content-Type": "application/json"
    }
    payload = {
        "contents": [
            {
                "parts": [
                    {
                        "fileData": {
                            "fileUri": file_uri,
                            "mimeType": mime_type
                        }
                    },
                    {
                        "text": prompt
                    }
                ]
            }
        ]
    }
    
    print(f"[*] Transkripsiyon ve analiz yapılıyor (Model: {model})...")
    response = requests.post(url, headers=headers, json=payload)
    if response.status_code != 200:
        raise Exception(f"API hatası (HTTP {response.status_code}): {response.text}")
        
    result = response.json()
    try:
        text = result["candidates"][0]["content"]["parts"][0]["text"]
        return text
    except (KeyError, IndexError) as e:
        raise Exception(f"API yanıtı işlenemedi. Yanıt formatı uyumsuz: {result}") from e

def delete_gemini_file(file_name, api_key):
    url = f"https://generativelanguage.googleapis.com/v1beta/{file_name}?key={api_key}"
    try:
        response = requests.delete(url)
        if response.status_code == 200:
            print("[+] Geçici dosya Gemini sunucularından silindi.")
        else:
            print(f"[!] Geçici dosya silinirken hata oluştu: {response.text}")
    except Exception as e:
        print(f"[!] Geçici dosya silme hatası: {e}")

def main():
    parser = argparse.ArgumentParser(description="Ses kayıtlarını Gemini API kullanarak transkribe eder ve toplantı notları oluşturur.")
    parser.add_argument("audio_path", help="Yüklenecek ses dosyasının yolu (.mp3, .m4a, .wav vb.)")
    parser.add_argument("--api-key", help="Gemini API Key (Belirtilmezse GEMINI_API_KEY çevre değişkenine bakılır)")
    parser.add_argument("--output", help="Çıktı Markdown dosyasının yolu (Belirtilmezse ses dosyasıyla aynı klasörde oluşturulur)")
    parser.add_argument("--prompt", help="Özel bir prompt dosyası (.txt) yolu")
    parser.add_argument("--model", default="gemini-2.5-flash", help="Kullanılacak Gemini modeli (Varsayılan: gemini-2.5-flash)")
    
    args = parser.parse_args()
    
    # 1. Check API Key
    api_key = get_api_key(args.api_key)
    if not api_key:
        print("[-] HATA: Gemini API anahtarı bulunamadı!")
        print("Lütfen aşağıdaki yöntemlerden birini kullanın:")
        print("  1. Komut satırında --api-key <KEY> argümanını ekleyin.")
        print("  2. GEMINI_API_KEY çevre değişkenini tanımlayın.")
        print("  3. Kullanıcı ev dizinine (~/.env) veya çalışma dizinine GEMINI_API_KEY=your_key yazan bir .env dosyası ekleyin.")
        sys.exit(1)
        
    # 2. Check File path
    audio_path = args.audio_path
    if not os.path.exists(audio_path):
        print(f"[-] HATA: Belirtilen dosya bulunamadı: {audio_path}")
        sys.exit(1)
        
    # 3. Determine Output Path
    if args.output:
        output_path = args.output
    else:
        base_name, _ = os.path.splitext(audio_path)
        output_path = f"{base_name}_transkript.md"
        
    # 4. Determine Prompt
    prompt = DEFAULT_PROMPT
    if args.prompt:
        if os.path.exists(args.prompt):
            with open(args.prompt, "r", encoding="utf-8") as pf:
                prompt = pf.read()
        else:
            print(f"[!] UYARI: Belirtilen prompt dosyası bulunamadı, varsayılan kullanılacak: {args.prompt}")

    file_name = None
    try:
        # Step 1: Upload
        file_info = upload_file_resumable(audio_path, api_key)
        file_name = file_info.get("name")  # e.g., 'files/xyz123'
        file_uri = file_info.get("uri")
        mime_type = file_info.get("mimeType")
        
        # Step 2: Wait for processing
        wait_for_file_active(file_name, api_key)
        
        # Step 3: Generate content
        transcript_text = generate_transcript(file_uri, mime_type, prompt, api_key, args.model)
        
        # Step 4: Write to file
        with open(output_path, "w", encoding="utf-8") as out_f:
            out_f.write(transcript_text)
            
        print(f"[+] Başarılı! Çıktı dosyası oluşturuldu: {output_path}")
        
    except Exception as e:
        print(f"[-] HATA OLUŞTU: {e}")
        sys.exit(1)
    finally:
        # Step 5: Clean up file on Google servers
        if file_name and api_key:
            delete_gemini_file(file_name, api_key)

if __name__ == "__main__":
    main()
