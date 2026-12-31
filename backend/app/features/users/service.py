"""Service for User operations"""

from uuid import UUID

from app.core.enums import UserRole
from app.core.helper import convert_enums_to_values
from app.features.users import repository
from app.features.users.model import User, UserCreate, UserUpdate
from fastapi import HTTPException


async def create_user(user_create: UserCreate, user, db) -> User:
    """
    Create or sync user profile and resolve role server-side.
    """
    user_uuid = UUID(str(user['id'])) if isinstance(user['id'], str) else user['id']
    data = user_create.model_dump(mode='python')
    data['user_id'] = str(user_uuid)
    data = convert_enums_to_values(data)

    user_name = data.get('user_name')
    email = data.get('email')
    fcm_token = data.get('fcm_token')
    role = data.get("role", UserRole.guest.value)
    if role == "admin":
        role = UserRole.guest.value

    # 1. Check if user already exists by user_id
    user_row = await db.fetchrow("SELECT * FROM users WHERE user_id = $1", user_uuid)

    # 2. If not found by user_id, check if user exists by email
    if not user_row and email:
        user_row = await db.fetchrow("SELECT * FROM users WHERE email = $1", email)
        if user_row:
            await db.fetchrow(
                "UPDATE users SET user_id = $1, fcm_token = COALESCE($2, fcm_token) WHERE email = $3",
                user_uuid, fcm_token, email
            )
            user_row = await db.fetchrow("SELECT * FROM users WHERE user_id = $1", user_uuid)

    # 3. If still not found, create new user row
    if not user_row:
        user_row = await db.fetchrow(
            repository.create_user_query,
            user_uuid, user_name, email, fcm_token, role
        )

    user_dict = dict(user_row)
    user_dict["user_id"] = str(user_dict["user_id"])

    # 4. Link student AFTER user is created
    await db.fetch(
        repository.link_user_to_student_query,
        user_dict['user_id'],
        user_dict['email']
    )

    return User(**user_dict)


async def get_user(user_id: UUID, db) -> User:
    """Get user profile by ID"""
    user_row = await db.fetchrow(
        repository.get_user_by_id_query,
        user_id
    )
    
    if not user_row:
        raise ValueError(f"User {user_id} not found")
    
    user_dict = dict(user_row)
    return User(**user_dict)


async def update_user(user_id: UUID, body: UserUpdate, db) -> User:
    """Update user profile / FCM token for push notifications"""
    
    # COALESCE preserves existing DB values if body fields are None
    query = """
        UPDATE users
        SET 
            email = COALESCE($1, email),
            user_name = COALESCE($2, user_name),
            role = COALESCE($3, role),
            fcm_token = COALESCE($4, fcm_token)
        WHERE user_id = $5
        RETURNING user_id, user_name, role, email, fcm_token, created_at;
    """
    
    user_row = await db.fetchrow(
        query,
        body.email,
        body.user_name,
        body.role,
        body.fcm_token,
        user_id,
    )

    if not user_row:
        raise HTTPException(
            status_code=404, 
            detail=f"User with ID {user_id} not found"
        )

    return User(**dict(user_row))

async def check_user_role(user, db):
    user_uuid = UUID(str(user["id"])) if isinstance(user["id"], str) else user["id"]

    row = await db.fetchrow(repository.check_role, user_uuid)

    if row is None:
        return None

    dict_row = dict(row)
    dict_row["user_id"] = str(dict_row["user_id"])

    return User(**dict_row)


async def verify_admin_and_set_role(password: str, user, db) -> bool:
    # 1. Fetch the single row securely
    row = await db.fetchrow("SELECT value FROM config WHERE key='admin_verification_code'")
    
    # 2. Prevent crash if table is empty
    if not row:
        print("VERIFICATION FAILED: No configuration row found in database.")
        return False
        
    stored_code = row['value']
    if password == stored_code:
        user_uuid = UUID(str(user['id'])) if isinstance(user['id'], str) else user['id']
        query = """
            UPDATE users
            SET role = 'admin'
            WHERE user_id = $1
            RETURNING user_id, user_name, role, email, fcm_token, created_at;
        """
        updated_row = await db.fetchrow(query, user_uuid)
        return updated_row is not None

    return False
