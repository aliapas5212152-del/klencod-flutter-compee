<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>راصد الأشخاص بالذكاء الاصطناعي</title>
    <!-- استدعاء مكتبات الذكاء الاصطناعي لرصد الأجسام -->
    <script src="https://jsdelivr.net"></script>
    <script src="https://jsdelivr.net"></script>
    <style>
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background-color: #121212;
            color: #ffffff;
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            min-height: 100vh;
            margin: 0;
            padding: 20px;
            text-align: center;
        }
        h1 {
            color: #4caf50;
            margin-bottom: 10px;
        }
        #status {
            font-size: 1.2rem;
            margin-bottom: 20px;
            color: #ffcc00;
        }
        .video-container {
            position: relative;
            width: 100%;
            max-width: 640px;
            border: 3px solid #333;
            border-radius: 12px;
            overflow: hidden;
            box-shadow: 0 8px 20px rgba(0,0,0,0.5);
        }
        video {
            width: 100%;
            height: auto;
            display: block;
        }
        canvas {
            position: absolute;
            top: 0;
            left: 0;
            width: 100%;
            height: 100%;
        }
        #salawat-banner {
            display: none;
            margin-top: 20px;
            padding: 15px 30px;
            background-color: #1b5e20;
            border: 2px solid #4caf50;
            border-radius: 10px;
            font-size: 1.5rem;
            font-weight: bold;
            color: #fff;
            animation: pulse 1s infinite;
        }
        button {
            margin-top: 20px;
            padding: 12px 28px;
            font-size: 1.1rem;
            background-color: #4caf50;
            color: white;
            border: none;
            border-radius: 8px;
            cursor: pointer;
            transition: background 0.3s;
        }
        button:hover {
            background-color: #45a049;
        }
        @keyframes pulse {
            0% { transform: scale(1); }
            50% { transform: scale(1.03); }
            100% { transform: scale(1); }
        }
    </style>
</head>
<body>

    <h1>راصد الذكاء الاصطناعي</h1>
    <div id="status">اضغط على زر "بدء التشغيل" لتفعيل الكاميرا والصوت</div>

    <div class="video-container">
        <video id="webcam" autoplay playsinline muted></video>
        <canvas id="canvas"></canvas>
    </div>

    <div id="salawat-banner">اللهم صلِّ على محمد وعلى آل محمد</div>

    <button id="start-btn" onclick="initApp()">بدء التشغيل</button>

    <script>
        const video = document.getElementById('webcam');
        const canvas = document.getElementById('canvas');
        const ctx = canvas.getContext('2d');
        const statusText = document.getElementById('status');
        const banner = document.getElementById('salawat-banner');
        const startBtn = document.getElementById('start-btn');

        let model = null;
        let lastSpokenTime = 0;
        const cooldownMs = 6000; // فترة الانتظار بين كل نطق وآخر (6 ثوانٍ)

        // دالة النطق الصوتي باللغة العربية
        function speakSalawat() {
            const now = Date.now();
            // التأكد من عدم تكرار الصوت بشكل مزعج ومستمر
            if (now - lastSpokenTime > cooldownMs) {
                lastSpokenTime = now;
                
                // إظهار اللافتة على الشاشة
                banner.style.display = 'block';
                setTimeout(() => { banner.style.display = 'none'; }, 4000);

                // تشغيل النطق الصوتي المدمج في المتصفح
                window.speechSynthesis.cancel(); // إيقاف أي صوت سابق
                const utterance = new SpeechSynthesisUtterance("اللهم صلي على محمد وعلى آل محمد");
                utterance.lang = 'ar-SA'; // ضبط اللغة العربية
                utterance.rate = 0.95; // سرعة النطق
                window.speechSynthesis.speak(utterance);
            }
        }

        // تهيئة التطبيق والكاميرا
        async function initApp() {
            startBtn.style.display = 'none';
            statusText.innerText = "جاري تحميل نموذج الذكاء الاصطناعي...";

            try {
                // تحميل نموذج رصد الأجسام
                model = await cocoSsd.load();
                statusText.innerText = "جاري فتح الكاميرا...";

                // طلب الإذن لفتح الكاميرا
                const stream = await navigator.mediaDevices.getUserMedia({
                    video: { facingMode: "user" }, // الكاميرا الأمامية (غيرها إلى environment للخلفية)
                    audio: false
                });
                video.srcObject = stream;

                video.onloadeddata = () => {
                    canvas.width = video.videoWidth;
                    canvas.height = video.videoHeight;
                    statusText.innerText = "الراصد يعمل الآن... في انتظار مرور شخص";
                    detectFrame();
                };
            } catch (error) {
                statusText.innerText = "حدث خطأ: تأكد من منح صلاحية الكاميرا أو تشغيل الملف عبر خادم محلي (HTTPS / Localhost).";
                console.error(error);
            }
        }

        // حلقة الرصد المستمرة
        async function detectFrame() {
            const predictions = await model.detect(video);
            
            // مسح الرسم السابق
            ctx.clearRect(0, 0, canvas.width, canvas.height);

            let personDetected = false;

            predictions.forEach(prediction => {
                // التحقق إذا كان الجسم المرصود هو "شخص" وبنسبة ثقة أعلى من 60%
                if (prediction.class === 'person' && prediction.score > 0.6) {
                    personDetected = true;

                    // رسم مربع أخضر حول الشخص
                    const [x, y, width, height] = prediction.bbox;
                    ctx.strokeStyle = '#4caf50';
                    ctx.lineWidth = 4;
                    ctx.strokeRect(x, y, width, height);

                    // كتابة النص فوق المربع
                    ctx.fillStyle = '#4caf50';
                    ctx.font = 'bold 18px Arial';
                    ctx.fillText('تم رصد شخص', x, y > 20 ? y - 10 : 20);
                }
            });

            if (personDetected) {
                speakSalawat();
            }

            // تكرار الفحص في الإطار التالي
            requestAnimationFrame(detectFrame);
        }
    </script>
</body>
</html>
