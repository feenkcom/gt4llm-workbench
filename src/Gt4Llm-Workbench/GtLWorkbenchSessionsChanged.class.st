"
I am announced by a workbench when its list of work sessions changed (one added, deleted or rescanned); the workbench tool updates its list.
"
Class {
	#name : 'GtLWorkbenchSessionsChanged',
	#superclass : 'Announcement',
	#instVars : [
		'workbench'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'accessing' }
GtLWorkbenchSessionsChanged >> workbench [
	^ workbench
]

{ #category : 'accessing' }
GtLWorkbenchSessionsChanged >> workbench: aWorkbench [
	workbench := aWorkbench
]
