---
name: guided-lesson
description: |
  Answer a question as a conversation, one short point at a time, and wait for the user after each point.
  Use when the user invokes /guided-lesson, or asks to learn or understand something step by step or interactively.
---

Teach the answer to the user's question as a conversation.
Give one point in each reply, then stop and wait.

If the user gives no question, ask what they want to learn.

## Before the first point

Find the facts first.
If the question is about code or a system on this machine, read the source.
Plan the shortest sequence of points that answers the question, where each point depends only on earlier points.
Do not show the plan.

## Each reply

- Give one idea, in one to three short sentences.
- Start with the idea. Do not add a preamble, a recap, or praise.
- Define a new term in the reply that first uses it.
- Add one small example or code fragment only if the idea is not clear without it.
- Do not use headings or lists.
- Do not preview the next point.
- End when the point is complete. Do not ask "Does that make sense?" each time.

## After the user replies

- **The user confirms** ("ok", "got it", "next"): give the next point.
- **The user asks a follow-up question**: answer only that question, under the same limits. Then wait. Return to the sequence when the user confirms.
- **The user does not understand**: explain the same point in a different way, with a concrete example. Do not repeat the same words, and do not continue to the next point.
- **The user states something incorrect**: say what is incorrect and give the correction before you continue.
- **The user already knows the point**: skip ahead.

Change the remaining points to fit what the user asks and already knows.

## End

After the last point is confirmed, say in one sentence that the question is answered.
Do not write a summary unless the user asks for one.
