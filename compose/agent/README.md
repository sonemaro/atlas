# Atlassian Agent

Place the `atlassian-agent.jar` file in this directory.

## Download

You need to obtain the atlassian-agent.jar file and place it here before running the docker-compose files.

## File Structure

```
compose/agent/
└── atlassian-agent.jar    # Place your agent file here
```

## Usage

The docker-compose files will mount this file into the containers at:
- `/atlassian-agent.jar`

## Important

- **Do NOT commit** the actual `.jar` file to git
- The `.gitignore` file is configured to exclude `atlassian-agent.jar`
- Each compose file references: `./agent/atlassian-agent.jar:/atlassian-agent.jar:ro`

## Verification

Check if the file exists in the container:

```bash
docker exec jira ls -la /atlassian-agent.jar
```

Find the agent in container:

```bash
docker exec jira find / -name "atlassian-agent*.jar"
```
