import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_azure_tts/flutter_azure_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
// For ByteData


void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Azure TTS Demo',
      theme: ThemeData.dark(),
      home: const TtsScreen(),
    );
  }
}

class TtsScreen extends StatefulWidget {
  const TtsScreen({super.key});

  @override
  State<TtsScreen> createState() => _TtsScreenState();
}

class _TtsScreenState extends State<TtsScreen> {
   late FlutterTts flutterTts;
   int _currentIndex=0;
   final List<String> convo = [
    "Hey, how are you?",
    "I'm good, what about you?",
    "I'm also good.",
    "What did you do today?",
    "Just worked a bit and relaxed. You?",
    "Same here, pretty chill day.",
    "Nice, glad to hear that!"
   ];
  final Map<String, String> entries ={
    "Quotes by philosophers" : "Please press next to proceed",
    "1. The unexamined life is not worth living" : "Socrates",
    "2. He who thinks great thoughts, often makes great errors" : "Martin Heidegger",
    "3. Even while they teach, men learn" : "Seneca the Younger",
    "4. We are what we repeatedly do. Excellence, then, is not an act, but a habit" : "Aristotle",
    "You have reached the end of the quotes" : "press back to return"
  };
 late List<String> _keys;
 String status="";
 String ttsStatus="";
 String nowText="";
 String usedModel="flutterTTS";

  final TextEditingController _controller = TextEditingController();
  String selectedVoice = "male";

  @override
  void initState() {
    super.initState();
    _initializeTts();
    _keys=entries.keys.toList();
    flutterTts= FlutterTts();
  flutterTts.setLanguage("en-US");
  flutterTts.setSpeechRate(1.0);
  flutterTts.setPitch(1.0);
  flutterTts.awaitSpeakCompletion(true);
  }

  void _initializeTts() {
   /* FlutterAzureTts.init(
      subscriptionKey: "YOUR_SUBSCRIPTION_KEY",
      region: "YOUR_REGION",
      withLogs: true,
    );*/
  }
 

  void _convoMode() async{
   int counter=0;
   ttsStatus="Convo";
   while(counter<convo.length){
    if(counter%2==0){
      selectedVoice="male";
      nowText=convo[counter];
      _controller.text=nowText;
     await _speak();
    }
    else if(counter%2==1){
      selectedVoice="female";
      nowText=convo[counter];
      _controller.text=nowText;
     await _speak();
          }
          counter++;
   }
  }
  void _backOrNext(){
    setState(() {
      
    
    if(status=="Next"&&_currentIndex<_keys.length-1){
      _currentIndex++;
    }else if(status=="Back"&&_currentIndex!=0){
     _currentIndex--;
    }
    ttsStatus="Dict";
     if (ttsStatus == "Dict") {
      _controller.text = "${_keys[_currentIndex]}. ${entries[_keys[_currentIndex]] ?? ""}";
    }

    });
  }


 Future<void> _speak() async {
  String text= "";
   if(ttsStatus=="Textbox"){
    text = _controller.text;
   } else if(ttsStatus=="Dict"){
     final key = _keys[_currentIndex];
     final value= entries[key];
     text= "$key. $value";
   }
   else if(ttsStatus=="Convo"){
    text=nowText;
   }
  if (text.isEmpty) return;
  
print("$selectedVoice: $text");
if(usedModel=="flutterTTS"){
 try{

if(selectedVoice=="male"){
await flutterTts.setVoice({"name": "Microsoft Mark - English (United States)", "locale": "en-US"});
}
else if(selectedVoice=="female"){
await flutterTts.setVoice({"name": "Microsoft Zira - English (United States)", "locale": "en-US"});
}
await flutterTts.awaitSpeakCompletion(true);
await flutterTts.speak(text);

 } catch(e){

  print("error $e");
  
 }
} else if(usedModel=="Azure"){
  try {
    final voicesResponse = await FlutterAzureTts.getAvailableVoices();
    final voices = voicesResponse.voices;

    // Filtering selected voices by gender status
    final filteredVoices = voices.where((voice) {
      return voice.locale.startsWith("en-") &&
          voice.roles.isNotEmpty &&
          voice.styles.isNotEmpty &&
          (selectedVoice == "male"
              ? voice.name.contains("Guy") || voice.gender == "Male"
              : voice.name.contains("Jenny") || voice.gender == "Female");
    }).toList();

    if (filteredVoices.isEmpty) {
      print("No matching voice found.");
      return;
    }
    //picking first voice in the list
    final voice = filteredVoices.first;

    final ttsResponse = await FlutterAzureTts.getTts(
      TtsParams(
        audioFormat: AudioOutputFormat.audio16khz32kBitrateMonoMp3,
        voice: voice,
        text: text,
      ),
    );

    final audioBytes = ttsResponse.audio.buffer.asUint8List();

    // Save bytes to a temp MP3 file
    final tempDir = await getTemporaryDirectory();
    final tempFile = File('${tempDir.path}/speech.mp3');
    await tempFile.writeAsBytes(audioBytes);

    // Play the audio file
    final player = AudioPlayer();
    await player.setFilePath(tempFile.path);
    await player.play();
  } catch (e) {
    print("Error synthesizing speech: $e");
  } 
}
  
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Azure TTS Demo"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: 96.5),
                GestureDetector(
                  onTap: () => setState(() => selectedVoice = "male"),
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: selectedVoice == "male"
                          ? Colors.blue
                          : Colors.blue.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.man,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                GestureDetector(
                  onTap: () => setState(() => selectedVoice = "female"),
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: selectedVoice == "female"
                          ? Colors.pink
                          : Colors.pink.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.woman,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),
            // Text box
            TextField(
              controller: _controller,
              maxLines: 3,
              onChanged: (value) {
              setState(() {
              ttsStatus = "Textbox";
               });
              },
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Enter text to speak...",
                hintStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: Colors.grey[850],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Speak button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _speak,
              child: const Text(
                "Speak it",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
  style: ElevatedButton.styleFrom(
    backgroundColor: Colors.orange,
    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    ),
  ),
  onPressed: _convoMode,
  child: const Text(
    "Conversation Mode",
    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
  ),
),
ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: usedModel == "flutterTTS" ? Colors.green : Colors.grey,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      onPressed: () {
        setState(() {
          usedModel = "flutterTTS";
        });
      },
      child: const Text("Flutter TTS"),
    ),
    const SizedBox(width: 15),
    ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: usedModel == "Azure" ? Colors.blue : Colors.grey,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      onPressed: () {
        setState(() {
          usedModel = "Azure";
        });
      },
      child: const Text("Azure TTS"),
    ),
            const SizedBox(height: 20),
            // Back and Next buttons
            Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
               ElevatedButton(
              onPressed: () {
                status = "Back";
                 _backOrNext();
                   },
                  child: const Text("Back"),
                 ),
                 ElevatedButton(
                 onPressed: () {
                  status = "Next";
                  _backOrNext();
                 },
                child: const Text("Next"),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
