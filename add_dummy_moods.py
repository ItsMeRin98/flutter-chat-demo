import firebase_admin
from firebase_admin import credentials, firestore
import random
import time

# 1. Setup connection
# Ensure your serviceAccountKey.json is in the main folder
cred = credentials.Certificate("serviceAccountKey.json")
if not firebase_admin._apps:
    firebase_admin.initialize_app(cred)
db = firestore.client()

def inject_moods():
    # This is your exact Hero ID from your Firestore
    user_id = "2oOJQSAWnrWlXVfTtj73MqhBKg43" 
    mood_options = ["Happy 😊", "Neutral 😐", "Stressed 😫", "Relaxed 😌", "Anxious 😰"]
    
    print(f"Injecting 10 days of mood data for Hero... 💉🥜")
    
    # This creates a history for the last 10 days
    for i in range(10):
        # Calculate a timestamp for 'i' days ago in milliseconds
        days_ago_in_ms = int((time.time() - (i * 86400)) * 1000)
        
        chosen_mood = random.choice(mood_options)
        
        data = {
            "mood": chosen_mood,
            "timestamp": days_ago_in_ms
        }
        
        # Add to the 'moods' sub-collection for your hero ID
        db.collection('users').document(user_id).collection('moods').add(data)
        print(f"Added {chosen_mood} for {i} days ago.")

    print("--- SUCCESS! Hero now has a full history. ---")

if __name__ == "__main__":
    inject_moods()