import firebase_admin
from firebase_admin import credentials, firestore
import pandas as pd

# 1. Setup
cred = credentials.Certificate("serviceAccountKey.json")
if not firebase_admin._apps:
    firebase_admin.initialize_app(cred)
db = firestore.client()

def auto_export_hero():
    print("Searching for 'hero' automatically... 🔍")
    
    # This finds the user with nickname 'hero' so you don't have to type the ID!
    users_ref = db.collection('users').where('nickname', '==', 'hero').stream()
    
    data_list = []
    for user in users_ref:
        user_id = user.id
        nickname = user.to_dict().get('nickname')
        
        # Get the 11 moods we see in your Firebase
        moods = db.collection('users').document(user_id).collection('moods').get()
        
        for mood_doc in moods:
            m = mood_doc.to_dict()
            data_list.append({
                "Nickname": nickname,
                "UserID": user_id,
                "Mood": m.get('mood'),
                "Time": pd.to_datetime(m.get('timestamp'), unit='ms') if m.get('timestamp') else "No Time"
            })

    if not data_list:
        print("❌ Still couldn't find data. Double-check your Firebase connection!")
    else:
        df = pd.DataFrame(data_list)
        df.to_excel("mood_report_hero.xlsx", index=False)
        print(f"✅ SUCCESS! Found {len(data_list)} moods for Hero. File updated.")

if __name__ == "__main__":
    auto_export_hero()