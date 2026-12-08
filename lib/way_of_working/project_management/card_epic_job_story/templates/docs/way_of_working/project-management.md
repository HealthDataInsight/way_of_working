---
layout: page
---
# Project Management

We use a Project Card > Epic > Job Story hierarchy to manage our projects within GitHub.

...

## Project Artefact Hierarchy

### Project Card

#### Responsibility Assignment Matrix

We are using CARS for our Responsibility Assignment Matrix (RAM). It is a variation on the classic RACI matrix. CARS responsibilities are defined as:

* **Communicate**: a catch-all for both RACI consult and inform to identify anyone who should be communicated with regarding a task, typically an end client.
* **Approve**: as a PM how do I know this piece of work has been completed to the right level of quality? Maybe trust the person identified as Responsible, if they tell me its complete then I’m happy. Maybe I need to approve that piece of work myself or perhaps a formal approval from a quality inspector, senior manager or group of people is required.
* **Responsible**: as in RACI, this is the person doing the work. As a PM I want a single person marked down as Responsible. Who is the point person, who has responsibility for this task?
* **Support**: often work is not undertaken by only one team member but they might be supported by others. This clarifies the role of other team members as assisting with the task, but not being the named individual who has overall responsibility.

See <https://wellingtone.co.uk/raci-matrix-or-cars/> for a good article comparing it to the RACI matrix.

### Milestones

### Epic

### Job Story

### Tasks

## Usage

### Adding project management to your project

To add the project management templates to your project, run the following at the command line:

```bash
way_of_working init project_management
```

The issue templates apply the `epic` and `job-story` labels, but GitHub only applies labels that already exist in the repository. If you use the GitHub audit, it checks for them and creates any that are missing when run with `--fix`:

```bash
way_of_working exec audit_github --rule project_management/card_epic_job_story --fix
```
