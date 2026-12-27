"
I am how a worker orchestrator tells the controlling agent about its ready workers.

A worker is a work session the orchestrator launched ({{gtClass:GtLWorkerOrchestrator}}), usually an image without an agent, that another agent, the controlling agent, uses through the worker's MCP server. {{gtClass:GtLWorkerJsonExport}}, the default, writes a JSON file per worker; {{gtClass:GtLClaudeSubAgentWorkerExport}} writes a Claude Code sub-agent per worker into an agent folder. A subclass writes in {{gtMethod:GtLWorkerExport>>#writeWorkers:}}, answers in {{gtMethod:GtLWorkerExport>>#problems}} what keeps the controlling agent from using what it writes (the orchestrator then refuses to launch and to export), and in {{gtMethod:GtLWorkerExport>>#notes}} what its last export kept as it was. A client exports differently by subclassing either export.
"
Class {
	#name : 'GtLWorkerExport',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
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
