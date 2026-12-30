from fastapi import FastAPI
from fastapi import Response

app = FastAPI()

@app.get("/")
def root():
    return {"message": "hello from ECS"}

@app.get("/health")
def health():
    return Response(status_code=500)
