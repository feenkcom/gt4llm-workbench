"
I am announced when something of a work session changed.

The aspects are its status, an operation, its agent, the activity of its transcript, its title, its settings, its MCP servers, a tool call of its image and the properties of its agent session.

My aspect names what changed. A work session announces me on its own announcer and on its workbench's ({{gtMethod:GtLWorkbench>>#announcer}}), so a view of one work session and a list of all of them both update on me. The monitor announces me only when a probe or a record it applied changed something, and only after the change is persisted.
"
Class {
	#name : 'GtLWorkSessionChanged',
	#superclass : 'Announcement',
	#instVars : [
		'workSession',
		'aspect'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'accessing' }
GtLWorkSessionChanged >> aspect [
	^ aspect
]

{ #category : 'accessing' }
GtLWorkSessionChanged >> aspect: aSymbol [
	aspect := aSymbol
]

{ #category : 'accessing' }
GtLWorkSessionChanged >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLWorkSessionChanged >> workSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'accessing' }
GtLWorkSessionChanged >> workbench [
	^ workSession workbench
]
