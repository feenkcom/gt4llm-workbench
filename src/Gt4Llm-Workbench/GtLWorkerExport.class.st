"
I am how a worker orchestrator tells the controlling agent about its ready workers. GtLWorkerJsonExport writes agent-<port>.json files; GtLClaudeSubAgentWorkerExport writes one Claude sub-agent per worker into an agent folder. A client exports differently by subclassing either.
"
Class {
	#name : 'GtLWorkerExport',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
}

{ #category : 'validating' }
GtLWorkerExport >> notes [
	"What my last export kept as it was, and why."

	^ #()
]

{ #category : 'validating' }
GtLWorkerExport >> problems [
	"What keeps the controlling agent from using what I write."

	^ #()
]

{ #category : 'accessing' }
GtLWorkerExport >> serverNameOf: aWorkSession [
	"The name the controlling agent sees the worker's MCP server by (its service's serverName, worker_<port> by default)."

	| aService |
	aService := aWorkSession mcpService.
	^ aService spec serverNameFor: aService port
]

{ #category : 'exporting' }
GtLWorkerExport >> writeWorkers: theWorkSessions [
	"Tells the controlling agent about the ready workers theWorkSessions; answers the files written."

	^ self subclassResponsibility
]
