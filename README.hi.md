<p align="center"><img src="docs/images/pipit.svg" width="96" alt=""></p>
<h1 align="center">DeskPipit</h1>
<p align="center"><a href="README.md">English</a> · <b>हिन्दी</b></p>
<p align="center">अपने Windows कंप्यूटर को सिर्फ़ अपने Android फ़ोन से चलाएँ।</p>

DeskPipit, [RustDesk](https://github.com/rustdesk/rustdesk) 1.5.5 का बदला हुआ रूप है। स्क्रीन, आवाज़, कीबोर्ड और फ़ाइलें भेजने का काम RustDesk का है। DeskPipit उसमें साइन-इन पर सख़्त ताला और अपनी स्क्रीनें जोड़ता है। यह अलग प्रोजेक्ट है और RustDesk टीम ने इसे न बनाया है, न इसका समर्थन किया है।

## सोर्स कोड कहाँ मिलेगा

[GitHub Releases](https://github.com/NikhilGupta777/deskpipit/releases) से **DeskPipit source ZIP** चुनें। इसमें साझा लाइब्रेरी का सोर्स भी है। यह डेवलपर प्रीव्यू है। इसमें Windows इंस्टॉलर या Android APK नहीं है। [बिल्ड गाइड](docs/BUILD.md) और [रिलीज़ जाँच सूची](.github/RELEASE.md) पढ़ें।

## इसमें अलग क्या है

- **सिर्फ़ मंज़ूर किए गए फ़ोन।** हर फ़ोन अपनी निजी key से पहचान साबित करता है। सही पासवर्ड जानने वाला अजनबी भी अंदर नहीं आ सकता।
- **Google Authenticator ज़रूरी है।** हर कोड एक ही बार चलता है।
- **पाँच गलत कोशिशों पर** वह फ़ोन 15 मिनट के लिए बंद हो जाता है।
- **एक ही दिशा।** कंप्यूटर सिर्फ़ चलाया जा सकता है और फ़ोन सिर्फ़ चला सकता है।
- **कुछ छिपा नहीं।** कंप्यूटर पर हाल की गतिविधि का सीमित रिकॉर्ड दिखता है।

## शुरुआती परीक्षण

यह सोर्स कोड परीक्षण के लिए है। अभी इस बदलाव का पूरा बिल्ड और वास्तविक डिवाइस पर परीक्षण बाकी है। पुराने MyDesk नाम से Windows सेवा और Authenticator की एंट्री दिख सकती है।

सार्वजनिक RustDesk सर्वर के लिए फ़ोन में **Security → All settings → Account → Login** खोलें। फिर Windows पर **Approve a phone** दबाएँ और पाँच मिनट में फ़ोन से जुड़ें। दोनों डिवाइस पर पूरा फ़ोन कोड मिलाएँ। कोड अलग होने पर नेटवर्क बंद करें और सभी फ़ोन ब्लॉक करें।

[हिन्दी वेबसाइट](https://nikhilgupta777.github.io/deskpipit/hi/) · [सेटअप गाइड](docs/GUIDE.hi.md) · [वीडियो](https://nikhilgupta777.github.io/deskpipit/watch/) · [अपना सर्वर](docs/SERVER.md) · [सुरक्षा](SECURITY.md) · [AGPL v3](LICENCE)
