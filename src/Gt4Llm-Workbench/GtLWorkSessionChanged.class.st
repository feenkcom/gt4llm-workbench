"
I am announced by a work session when an aspect of it changed (state, operation, agent); views and tools update on me.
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
