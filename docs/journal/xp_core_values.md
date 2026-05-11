# XP Core Values

Throughout the development of EventNest, our team heavily emphasized **Communication** and **Feedback**, two essential Extreme Programming (XP) core values.

## 1. Communication
In a fast-paced academic project involving full-stack components and cloud deployments, maintaining clear and constant communication was vital.
- **Daily Check-ins**: Even though we did not hold formal 15-minute daily standups every single day, we maintained a continuous discussion thread on our messaging platform. This allowed us to instantly notify each other of API changes, schema updates, or deployment roadblocks.
- **Code Reviews and Pair Programming**: For complex integrations—such as connecting the frontend Vue application with the JWT-protected backend routes—we often jumped on quick screen-sharing sessions to pair program and debug collaboratively.
- **Shared Understanding**: By clearly delineating component ownership (Jaya: Auth/Admin, Abhishek: Events/Maps, Aniket: RSVP/Notifications), everyone knew exactly who to communicate with when needing an integration hook or mock data.

## 2. Feedback
We relied on continuous feedback to refine both our application's UI/UX and its internal architecture.
- **Early Mockups to Working Prototypes**: We shared UI wireframes early in Sprint 1 and 2. Feedback from team members led to simplifying the event creation flow and adding clearer calendar integrations before we committed to the backend code.
- **Continuous API Testing**: As backend endpoints were deployed to our development environments, frontend developers provided immediate feedback regarding missing data fields or incorrect JSON structures, allowing rapid iterations.
- **Sprint Retrospectives**: At the end of each sprint, we evaluated what worked and what didn't. When we noticed that manual deployment was becoming a bottleneck, feedback led to prioritizing our automated AWS deployment strategy (Auto Scaling & ALB) earlier in the schedule.

By embedding these values into our daily workflow, we delivered a cohesive, scalable EventBrite clone that met all the project requirements on time.
