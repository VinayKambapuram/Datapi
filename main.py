from fastapi import FastAPI
from dotenv import load_dotenv

load_dotenv()

app = FastAPI(title="Datapi")

@app.get("/")
def read_root():
    return {"message": "Welcome to Datapi!"}
