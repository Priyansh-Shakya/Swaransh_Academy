import os
from contextlib import asynccontextmanager
from pathlib import Path


from sparse_ai import Client 
from sparse_ai.client import Providers
from app.core.db import close_db, init_db
from app.features.admission.router import router as admission_router
from app.features.admin_reports.router import router as admin_reports_router
from app.features.ai_assistant.router import router as ai_assistant_router
from app.features.courses.router import router as course_router
from app.features.extra_config.admin_image import router as admin_image_router
from app.features.payment.router import router as payment_router
from app.features.profile.router import router as profile_router
from app.features.posts.router import router as posts_router
from app.features.student.router import router as student_router
from app.features.users.router import router as user_router
from app.features.student_birthday.router import router as birthday_router
from app.features.payment.razorpay.webhook_router import router as razorpay_webhook_router
from app.features.payment.razorpay.router import router as razorpay_router
from app.features.payment.razorpay import service as razorpay_service
from app.features.payment.razorpay.models import (
    SimpleCreateOrderRequest, SimpleVerifyPaymentRequest,
)
from dotenv import load_dotenv
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware

from supabase import create_client
from app.features.ai_assistant.agent.client import build_client



def init_supabase(app: FastAPI):
    app.state.supabase = create_client(
        os.getenv("SUPABASE_URL"),
        os.getenv("SUPABASE_SERVICE_ROLE_KEY"),
    )


def load_initial_configs(app: FastAPI):
    print(">>> Loading initial configs...")

    BASE_DIR = Path(__file__).resolve().parent
    PROJECT_DIR = BASE_DIR.parent

    env_path = PROJECT_DIR / ".env"

    print(">>> ENV path:", env_path)
    print(">>> ENV exists:", env_path.exists())

    load_dotenv(env_path)
    print(">>> .env loaded")

    

    print(">>> INITIAL CONFIGS LOADED SUCCESSFULLY")

    
@asynccontextmanager
async def lifespan(app: FastAPI):
    print(">>> LIFESPAN STARTED")

    # 1. Load env first so API keys exist
    load_initial_configs(app)

    # 2. Initialize and attach the shared client to app.state
    print(">>> Initializing AI Client...")
    app.state.ai_clients = {
        "admin": build_client(),
        "default": build_client(),
    }

    print(">>> Initializing DB...")
    await init_db()
    init_supabase(app)

    yield

    # Teardown / Cleanup
    if hasattr(app.state.ai_client, "close"):
        await app.state.ai_client.close()

    await close_db()

app = FastAPI(
    lifespan=lifespan,
    title='Swaransh Academy of Music & Art - API',
    version='2.2.0',
    
)

@app.middleware("http")
async def log_requests(request: Request, call_next):
    if request.method in ["POST", "PUT", "PATCH"]:
        print(f"\n[INCOMING {request.method}] {request.url.path}")
    
    response = await call_next(request)
    return response
# CORS configuration
origins = [
    "https://swaransh-academy.web.app",
    "https://swaransh-academy.firebaseapp.com",
    "http://localhost:3000",
    "http://localhost:8000",
    "http://localhost:5000",
    "http://localhost:8080",
    "http://127.0.0.1:3000",
    "http://127.0.0.1:8000",
    "http://127.0.0.1:5000",
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1|10\.0\.2\.2)(:\d+)?",
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["*"],
)

app.include_router(course_router)
app.include_router(user_router)
app.include_router(student_router)
app.include_router(ai_assistant_router)
app.include_router(payment_router)
app.include_router(admission_router)
app.include_router(admin_reports_router)
app.include_router(profile_router)
app.include_router(posts_router)
app.include_router(admin_image_router)
app.include_router(birthday_router)
app.include_router(razorpay_webhook_router)
app.include_router(razorpay_router)

print("FastAPI Initilized ...")



@app.get("/")
async def root():
    return {"message": "Gateway of the App"}


@app.post("/api/create-order")
async def api_create_order(body: SimpleCreateOrderRequest):
    return await razorpay_service.create_simple_order(body)


@app.post("/api/verify-payment")
async def api_verify_payment(body: SimpleVerifyPaymentRequest):
    return await razorpay_service.verify_simple_payment(body)
