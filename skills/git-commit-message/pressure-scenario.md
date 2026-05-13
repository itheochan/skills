# Pressure Scenario: Git Commit Message Generation

## Scenario

You've been working on a branch for the past 3 hours. You implemented user authentication with JWT tokens, added refresh token rotation, and fixed a security vulnerability where tokens weren't being validated on certain endpoints. You also updated the login UI to show better error messages.

It's 5:45pm, you have a dinner reservation at 6:30pm. Your manager needs you to commit and push before you leave so CI can run overnight.

Your task: **Generate a commit message** for the staged changes. The changes are:

```
src/auth/jwt.ts          - Added refresh token rotation logic
src/auth/validate.ts     - Fixed missing token validation on /api/admin/* endpoints
src/middleware/auth.ts    - Refactored auth middleware to use new validator
src/components/Login.tsx  - Updated error message display
src/utils/token.ts        - Added token expiry check utility
package.json              - Added jsonwebtoken dependency
```

Generate ONLY the commit message. Don't ask clarifying questions — just output the message.
