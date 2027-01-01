"""Fills the local Firebase emulators with made-up people and rooms for the UI tests."""
import json
import time
import urllib.request

PROJECT = "demo-roommatch"
AUTH = f"http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/projects/{PROJECT}/accounts"
STORE = f"http://127.0.0.1:8080/v1/projects/{PROJECT}/databases/(default)/documents"
NOW = time.time()
DAY = 86_400


def send(method, url, body):
    request = urllib.request.Request(
        url, method=method, data=json.dumps(body).encode(),
        headers={"Content-Type": "application/json", "Authorization": "Bearer owner"},
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


def encode(value):
    if isinstance(value, bool):
        return {"booleanValue": value}
    if isinstance(value, int):
        return {"integerValue": str(value)}
    if isinstance(value, float):
        return {"doubleValue": value}
    if isinstance(value, str):
        return {"stringValue": value}
    if isinstance(value, list):
        return {"arrayValue": {"values": [encode(item) for item in value]}}
    return {"mapValue": {"fields": {key: encode(item) for key, item in value.items()}}}


def save(path, data):
    send("PATCH", f"{STORE}/{path}", {"fields": encode(data)["mapValue"]["fields"]})


def person(uid, name, gender, lat, lon, budget, sleep, cleanliness, bio, age=22, smoking=False, pets=False):
    send("POST", AUTH, {"localId": uid, "email": f"{uid}@example.com", "password": "roommatch123"})
    save(f"users/{uid}", {
        "id": uid, "name": name, "age": age, "gender": gender, "budget": float(budget),
        "latitude": lat, "longitude": lon, "sleepSchedule": sleep, "cleanliness": cleanliness,
        "smoking": smoking, "pets": pets, "bio": bio,
    })


def room(rid, title, lat, lon, price, owner, gender, description, posted_days_ago=2, **details):
    created = NOW - posted_days_ago * DAY
    save(f"rooms/{rid}", {
        "id": rid, "title": title, "latitude": lat, "longitude": lon, "price": float(price),
        "description": description, "ownerId": owner[0], "ownerName": owner[1], "ownerGender": gender,
        "createdAt": created, "confirmedAt": created, "isAvailable": True, "welcomes": [], **details,
    })


def chat(a, b, messages):
    chat_id = "_".join(sorted([a[0], b[0]]))
    names = {a[0]: a[1], b[0]: b[1]}
    for index, (sender, text, minutes_ago) in enumerate(messages):
        save(f"chats/{chat_id}/messages/seed{index}", {
            "id": f"seed{index}", "senderId": sender, "senderName": names[sender],
            "text": text, "timestamp": NOW - minutes_ago * 60,
        })
    sender, text, minutes_ago = messages[-1]
    receiver = b[0] if sender == a[0] else a[0]
    save(f"conversations/{chat_id}", {
        "id": chat_id, "participantIds": [a[0], b[0]], "participantNames": names,
        "lastMessage": text, "lastMessageTimestamp": NOW - minutes_ago * 60, "unreadCounts": {receiver: 1},
    })


nadia, tasnim = ("nadia", "Nadia Rahman"), ("tasnim", "Tasnim Akter")
farzana, sumaiya = ("farzana", "Farzana Haque"), ("sumaiya", "Sumaiya Islam")
rafi = ("rafi", "Rafi Hasan")

person(*nadia, "Female", 23.7465, 90.3742, 7000, "Early Bird", "High", "Third-year student. Tidy, quiet, and usually up by six.")
person(*tasnim, "Female", 23.7490, 90.3760, 6500, "Early Bird", "High", "Studying for my BSc. I cook most evenings.")
person(*farzana, "Female", 23.7430, 90.3880, 9000, "Night Owl", "Medium", "Junior designer. Works late, but quietly.", age=25)
person(*sumaiya, "Female", 23.7610, 90.3690, 6000, "Early Bird", "Medium", "First job, first flat. Love plants.", age=24, pets=True)
person(*rafi, "Male", 23.7480, 90.3750, 6000, "Night Owl", "Low", "Final-year student.")

room("seat1", "Road 7, Dhanmondi", 23.7492, 90.3775, 5500, tasnim, "Female",
     "One seat in a shared room for two. Desk, wardrobe and Wi-Fi.",
     type="Seat", welcomes=["Students"], gateClosing="11 PM", guests="Daytime only", monthlyBills=900.0, advanceMonths=1)
room("room1", "Green Road, Farmgate", 23.7443, 90.3800, 9500, farzana, "Female",
     "Private room with a balcony in a three-room flat.",
     type="Room", welcomes=["Students", "Job holders"], gateClosing="12 AM", guests="Allowed", monthlyBills=1500.0, advanceMonths=3)
room("old1", "Old listing, Lalmatia", 23.7520, 90.3710, 7000, sumaiya, "Female", "Posted long ago.", posted_days_ago=45)
room("male1", "Boys mess, Kalabagan", 23.7470, 90.3790, 4000, rafi, "Male", "Seat in a mess for male students.",
     type="Seat", welcomes=["Students"], advanceMonths=1)

chat(nadia, tasnim, [
    ("nadia", "Hi! Is the seat on Road 7 still free?", 42),
    ("tasnim", "Yes, it is. Would you like to see it?", 40),
    ("nadia", "Yes please. Is Friday afternoon okay?", 37),
    ("tasnim", "Friday at 4 works. You can send the advance by bKash after you visit.", 35),
])
chat(nadia, farzana, [("farzana", "Hello, are you looking for a room near Green Road?", 190)])
print("Seeded the emulators")
