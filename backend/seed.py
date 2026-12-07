import asyncio
from sqlalchemy.ext.asyncio import AsyncSession
from app.database import async_session
from app.models import User, MembershipPlan, FoodItem
from passlib.context import CryptContext

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

def get_password_hash(password):
    return pwd_context.hash(password)

async def seed_data():
    async with async_session() as session:
        # Check if admin exists
        from sqlalchemy import select
        result = await session.execute(select(User).where(User.username == 'admin'))
        admin = result.scalars().first()
        if not admin:
            admin = User(
                username='admin',
                password_hash=get_password_hash('Admin@123'),
                full_name='System Admin',
                email='admin@gym.com',
                role='admin'
            )
            session.add(admin)
        
        # Add plans
        plans = [
            ("Monthly", 30, 1200),
            ("Quarterly", 90, 3200),
            ("Half-Yearly", 180, 5800),
            ("Annual", 365, 10000)
        ]
        for name, duration, price in plans:
            result = await session.execute(select(MembershipPlan).where(MembershipPlan.name == name))
            if not result.scalars().first():
                session.add(MembershipPlan(name=name, duration_days=duration, price=price))

        # Add workout plans
        from app.models.extra_models import WorkoutPlan, WorkoutDay, Exercise
        result = await session.execute(select(WorkoutPlan).where(WorkoutPlan.name == 'Push/Pull/Legs (6-Day)'))
        if not result.scalars().first():
            w_plan = WorkoutPlan(name='Push/Pull/Legs (6-Day)', description='Standard PPL Routine', created_by=admin.id)
            session.add(w_plan)
            await session.flush()
            
            day1 = WorkoutDay(plan_id=w_plan.id, day_label='Day 1', focus='Push', sort_order=0)
            session.add(day1)
            await session.flush()
            session.add_all([
                Exercise(workout_day_id=day1.id, name='Barbell Bench Press', sets='4', reps='8-10', rest_seconds=90, sort_order=0),
                Exercise(workout_day_id=day1.id, name='Overhead Press', sets='3', reps='8-12', rest_seconds=90, sort_order=1),
                Exercise(workout_day_id=day1.id, name='Incline Dumbbell Press', sets='3', reps='10-12', rest_seconds=60, sort_order=2)
            ])
            
            day2 = WorkoutDay(plan_id=w_plan.id, day_label='Day 2', focus='Pull', sort_order=1)
            session.add(day2)
            await session.flush()
            session.add_all([
                Exercise(workout_day_id=day2.id, name='Barbell Row', sets='4', reps='8-10', rest_seconds=90, sort_order=0),
                Exercise(workout_day_id=day2.id, name='Lat Pulldown', sets='3', reps='10-12', rest_seconds=60, sort_order=1),
                Exercise(workout_day_id=day2.id, name='Barbell Curls', sets='3', reps='12-15', rest_seconds=60, sort_order=2)
            ])

        await session.commit()
        print("Base data seeded successfully.")

    await seed_workout_programs()


WEEKLY_PROGRAMS = [
    {
        "name": "Bro Split (6 Days)",
        "description": "Classic 6-day bodybuilding split dedicating each day (Monday–Saturday) to a primary muscle group for maximum hypertrophy. Sunday rest.",
        "difficulty": "intermediate",
        "goal_tag": "hypertrophy",
        "days": [
            {
                "week_day": "Monday",
                "day_label": "Monday — Chest",
                "focus": "Chest & Anterior Delts",
                "exercises": [
                    ("Barbell Bench Press", "4", "8-10", 120, "Control the eccentric for 2 seconds"),
                    ("Incline Dumbbell Press", "4", "10-12", 90, "30-degree bench angle"),
                    ("Decline Machine Chest Press", "3", "10-12", 90, None),
                    ("Cable Crossover Flyes", "3", "12-15", 60, "Peak contraction at midline"),
                    ("Chest Dips", "3", "AMRAP", 90, "Lean slightly forward"),
                ],
            },
            {
                "week_day": "Tuesday",
                "day_label": "Tuesday — Back",
                "focus": "Lats, Rhomboids & Lower Back",
                "exercises": [
                    ("Deadlift", "4", "5-6", 180, "Brace core before every rep"),
                    ("Wide-Grip Lat Pulldown", "4", "10-12", 90, "Drive elbows down to hips"),
                    ("Barbell Bent-Over Row", "4", "8-10", 120, None),
                    ("Seated Cable Row", "3", "10-12", 90, "Pause 1s at full squeeze"),
                    ("Straight-Arm Rope Pulldown", "3", "12-15", 60, None),
                ],
            },
            {
                "week_day": "Wednesday",
                "day_label": "Wednesday — Shoulders",
                "focus": "Delts & Traps",
                "exercises": [
                    ("Overhead Barbell Press", "4", "6-8", 120, None),
                    ("Seated Dumbbell Shoulder Press", "3", "10-12", 90, None),
                    ("Dumbbell Lateral Raises", "4", "15", 60, "Lead with elbows"),
                    ("Reverse Pec Deck / Face Pulls", "4", "15", 60, "Target rear delts"),
                    ("Barbell Shrugs", "3", "12-15", 60, None),
                ],
            },
            {
                "week_day": "Thursday",
                "day_label": "Thursday — Arms",
                "focus": "Biceps & Triceps",
                "exercises": [
                    ("Barbell Bicep Curl", "4", "8-10", 90, "No torso swing"),
                    ("Close-Grip Bench Press", "4", "8-10", 90, None),
                    ("Incline Dumbbell Curl", "3", "10-12", 60, "Full stretch at bottom"),
                    ("EZ-Bar Skull Crushers", "3", "10-12", 60, None),
                    ("Hammer Curls", "3", "12", 60, None),
                    ("Cable Rope Tricep Pushdown", "3", "12-15", 60, None),
                ],
            },
            {
                "week_day": "Friday",
                "day_label": "Friday — Legs",
                "focus": "Quads, Hamstrings & Calves",
                "exercises": [
                    ("Barbell Back Squat", "4", "6-8", 180, None),
                    ("Leg Press", "4", "10-12", 120, None),
                    ("Romanian Deadlift", "3", "8-10", 120, "Hinge at hips, soft knees"),
                    ("Leg Extensions", "3", "12-15", 60, None),
                    ("Lying Leg Curls", "3", "12-15", 60, None),
                    ("Standing Calf Raises", "4", "15-20", 60, "Pause at bottom stretch"),
                ],
            },
            {
                "week_day": "Saturday",
                "day_label": "Saturday — Core & Weak Points",
                "focus": "Abs, Conditioning & Pump",
                "exercises": [
                    ("Hanging Leg Raises", "4", "12-15", 60, None),
                    ("Cable Crunch", "3", "15", 60, None),
                    ("Plank Hold", "3", "60 sec", 45, None),
                    ("Cable Lateral Raises", "3", "15", 45, None),
                    ("Preacher Curl", "3", "12", 60, None),
                    ("Overhead Rope Tricep Extension", "3", "12-15", 60, None),
                ],
            },
        ],
    },
    {
        "name": "Push Pull Legs (6 Days)",
        "description": "High-frequency 6-day split (Monday–Saturday) hitting every muscle group twice per week. Sunday rest.",
        "difficulty": "intermediate",
        "goal_tag": "hypertrophy",
        "days": [
            {
                "week_day": "Monday",
                "day_label": "Monday — Push 1",
                "focus": "Chest, Shoulders & Triceps",
                "exercises": [
                    ("Barbell Bench Press", "4", "8-10", 120, None),
                    ("Incline Dumbbell Press", "3", "10-12", 90, None),
                    ("Overhead Barbell Press", "3", "8-10", 90, None),
                    ("Dumbbell Lateral Raises", "4", "15", 60, None),
                    ("Triceps Rope Pushdown", "3", "12-15", 60, None),
                    ("Overhead Triceps Extension", "3", "12", 60, None),
                ],
            },
            {
                "week_day": "Tuesday",
                "day_label": "Tuesday — Pull 1",
                "focus": "Back, Biceps & Rear Delts",
                "exercises": [
                    ("Barbell Bent-Over Row", "4", "8-10", 120, None),
                    ("Lat Pulldown", "3", "10-12", 90, None),
                    ("Seated Cable Row", "3", "10-12", 90, None),
                    ("Face Pulls", "3", "15", 60, None),
                    ("Barbell Curl", "3", "10-12", 60, None),
                    ("Hammer Curls", "3", "12", 60, None),
                ],
            },
            {
                "week_day": "Wednesday",
                "day_label": "Wednesday — Legs 1",
                "focus": "Quads, Hamstrings & Calves",
                "exercises": [
                    ("Barbell Back Squat", "4", "6-8", 180, None),
                    ("Leg Press", "3", "10-12", 120, None),
                    ("Romanian Deadlift", "3", "8-10", 120, None),
                    ("Leg Extensions", "3", "15", 60, None),
                    ("Seated Leg Curls", "3", "15", 60, None),
                    ("Standing Calf Raises", "4", "15-20", 60, None),
                ],
            },
            {
                "week_day": "Thursday",
                "day_label": "Thursday — Push 2",
                "focus": "Chest, Shoulders & Triceps",
                "exercises": [
                    ("Dumbbell Bench Press", "4", "8-10", 120, None),
                    ("Incline Cable Flyes", "3", "12-15", 90, None),
                    ("Seated Dumbbell Shoulder Press", "3", "10-12", 90, None),
                    ("Cable Lateral Raises", "4", "15", 60, None),
                    ("EZ-Bar Skull Crushers", "3", "10-12", 60, None),
                    ("Single-Arm Cable Pushdown", "3", "12-15", 60, None),
                ],
            },
            {
                "week_day": "Friday",
                "day_label": "Friday — Pull 2",
                "focus": "Back, Biceps & Rear Delts",
                "exercises": [
                    ("Pull-Ups", "4", "8-10", 120, None),
                    ("T-Bar Row", "3", "10-12", 90, None),
                    ("Straight-Arm Pulldown", "3", "12-15", 60, None),
                    ("Reverse Pec Deck", "3", "15", 60, None),
                    ("Preacher Curl", "3", "10-12", 60, None),
                    ("Incline Dumbbell Curl", "3", "12", 60, None),
                ],
            },
            {
                "week_day": "Saturday",
                "day_label": "Saturday — Legs 2",
                "focus": "Quads, Glutes, Hamstrings & Calves",
                "exercises": [
                    ("Hack Squat", "4", "8-10", 120, None),
                    ("Bulgarian Split Squats", "3", "10-12", 90, "Each leg"),
                    ("Lying Leg Curls", "3", "12-15", 60, None),
                    ("Walking Lunges", "3", "20 steps", 90, None),
                    ("Seated Calf Raises", "4", "15-20", 60, None),
                ],
            },
        ],
    },
]


async def seed_workout_programs() -> dict:
    from sqlalchemy import select
    from app.models.extra_models import WorkoutProgram, WorkoutDay, Exercise

    created = []
    skipped = []

    async with async_session() as session:
        admin_res = await session.execute(select(User).where(User.role == "admin"))
        admin = admin_res.scalars().first()
        admin_id = admin.id if admin else None

        for p_data in WEEKLY_PROGRAMS:
            existing_res = await session.execute(
                select(WorkoutProgram).where(WorkoutProgram.name == p_data["name"])
            )
            existing = existing_res.scalars().first()
            if existing:
                # Ensure it is published so members can see it
                if not existing.is_published:
                    existing.is_published = True
                skipped.append(p_data["name"])
                continue

            program = WorkoutProgram(
                name=p_data["name"],
                description=p_data["description"],
                difficulty=p_data["difficulty"],
                goal_tag=p_data["goal_tag"],
                is_published=True,
                created_by=admin_id,
            )
            session.add(program)
            await session.flush()

            for i, d_data in enumerate(p_data["days"]):
                day = WorkoutDay(
                    program_id=program.id,
                    day_label=d_data["day_label"],
                    focus=d_data["focus"],
                    sort_order=i,
                    week_day=d_data["week_day"],
                )
                session.add(day)
                await session.flush()

                for j, (ex_name, sets, reps, rest, notes) in enumerate(d_data["exercises"]):
                    session.add(
                        Exercise(
                            workout_day_id=day.id,
                            name=ex_name,
                            sets=sets,
                            reps=reps,
                            rest_seconds=rest,
                            notes=notes,
                            sort_order=j,
                        )
                    )

            created.append(p_data["name"])

        await session.commit()

    return {"created": created, "already_existed": skipped}

if __name__ == "__main__":
    asyncio.run(seed_data())
