---
name: transcribe-call
description: Ses dosyalarını (telefon görüşmesi, toplantı vb.) Gemini kullanarak transkribe eder ve toplantı notları oluşturur.
---

# Ses Kaydı Transkripsiyonu ve Toplantı Notları Hazırlama

Bu skill, kullanıcının telefon görüşmeleri veya toplantı ses kayıtlarını transkribe etmek ve bunlardan özetler/notlar çıkarmak amacıyla kullanılır.

## Kullanım Yönergeleri

Eğer kullanıcı bir ses dosyasını transkribe etmek veya özetlemek isterse, aşağıdaki scripti çalıştırarak işlemi gerçekleştirebilirsiniz.

### Komut Satırı Kullanımı
Kullanıcı terminalden doğrudan şu komutla çalıştırabilir:
```bash
python ./workspace <ses_dosyasi_yolu>
```

### Parametreler
- `<ses_dosyasi_yolu>`: İşlenecek ses dosyasının tam veya göreceli yolu (.mp3, .wav, .m4a vb.)
- `--api-key <key>`: Gemini API Key. (Eğer `GEMINI_API_KEY` çevre değişkeni veya `~/.env` dosyasında kayıtlıysa belirtilmesine gerek yoktur.)
- `--output <path>`: Çıktı dosyasının kaydedileceği yol. Varsayılan olarak ses dosyasıyla aynı dizinde `[dosya_adı]_transkript.md` adıyla kaydedilir.
- `--model <model>`: Kullanılacak model. (Varsayılan: `gemini-2.5-flash`)

### Çevre Değişkenleri
API Key'in her seferinde girilmesini engellemek için kullanıcının ev dizinindeki (`./workspace`) dosyasına şu satırı eklemesi önerilir:
```env
GEMINI_API_KEY=your_gemini_api_key_here
```
