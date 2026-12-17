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
    user_id_str = str(user_uuid)
    print('---------------- From user service python: User id:', user_id_str)
    data = user_create.model_dump(mode='python')
    data['user_id'] = user_id_str
    data = convert_enums_to_values(data)

    print("DEBUG data:", data)

    user_name = data.get('user_name')
    email = data.get('email')
    fcm_token = data.get('fcm_token')
    role = data.get("role", UserRole.guest.value)
    if role == "admin":
        print("SECURITY: Client attempted to create user directly as admin! Forcing role to guest.")
        role = UserRole.guest.value
    print(f"Role from service function: {role}")

    # 1. Check if user already exists by user_id
    user_row = await db.fetchrow("SELECT * FROM users WHERE user_id = $1", user_uuid)

    # 2. If not found by user_id, check if user exists by email
    if not user_row and email:
        user_row = await db.fetchrow("SELECT * FROM users WHERE email = $1", email)
        if user_row:
            print(f"Syncing user_id for existing email {email} -> {user_uuid}")
            await db.fetchrow(
                "UPDATE users SET user_id = $1, fcm_token = COALESCE($2, fcm_token) WHERE email = $3",
                user_uuid, fcm_token, email
            )
            user_row = await db.fetchrow("SELECT * FROM users WHERE user_id = $1", user_uuid)

    # 3. If still not found, create new user row
    if not user_row:
        print(f"Creating new user row for {user_uuid} ({email})")
        user_row = await db.fetchrow(
            repository.create_user_query,
            user_uuid, user_name, email, fcm_token, role
        )

    user_dict = dict(user_row)
    user_dict["user_id"] = str(user_dict["user_id"])

    # 4. Link student AFTER user is created
    result = await db.fetch(
        repository.link_user_to_student_query,
        user_dict['user_id'],
        user_dict['email']
    )
    print("Result of Student linking:", len(result))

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
    print("check_user_role user_uuid:", user_uuid)

    row = await db.fetchrow(repository.check_role, user_uuid)
    print("check_user_role row:", row)

    if row is None:
        print("No row found!")
        return None

    dict_row = dict(row)
    dict_row["user_id"] = str(dict_row["user_id"])
    print("check_user_role dict_row:", dict_row)

    return User(**dict_row)


async def verify_admin_and_set_role(password: str, user, db) -> bool:
    # 1. Fetch the single row securely
    row = await db.fetchrow("SELECT value FROM config WHERE key='admin_verification_code'")
    
    # 2. Prevent crash if table is empty
    if not row:
        print("VERIFICATION FAILED: No configuration row found in database.")
        return False
        
    stored_code = row['value']
    print("VERIFICATION CODE FROM DB: ", stored_code)
    
    if password == stored_code:
        user_uuid = UUID(str(user['id'])) if isinstance(user['id'], str) else user['id']
        print(f"VERIFICATION SUCCESSFUL: Promoting user {user_uuid} to admin in DB")
        query = """
            UPDATE users
            SET role = 'admin'
            WHERE user_id = $1
            RETURNING user_id, user_name, role, email, fcm_token, created_at;
        """
        updated_row = await db.fetchrow(query, user_uuid)
        print("PROMOTED USER ROW RESULT:", updated_row)
        return True

    return False
        #     updated_row = await db.fetchrow(query, user_uuid)
        #     print("PROMOTED USER ROW RESULT:", updated_row)
            

    return False
