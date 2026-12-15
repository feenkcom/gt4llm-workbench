"
I am the phlow tool that opens a work session with its tinted header; the inspector tool stays available as a second tab.
"
Class {
	#name : 'GtLWorkSessionTool',
	#superclass : 'GtPhlowTool',
	#instVars : [
		'workSession'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLWorkSessionTool class >> forWorkSession: aWorkSession [
	^ self new workSession: aWorkSession
]

{ #category : 'converting' }
GtLWorkSessionTool >> asElementDo: aBlock [
	^ aBlock
		cull: (GtLWorkSessionToolElement new workSession: workSession)
		cull: self
]

{ #category : 'accessing' }
GtLWorkSessionTool >> icon [
	^ BrGlamorousVectorIcons robot
]

{ #category : 'accessing' }
GtLWorkSessionTool >> name [
	^ 'Work session'
]

{ #category : 'accessing' }
GtLWorkSessionTool >> object [
	^ workSession
]

{ #category : 'accessing' }
GtLWorkSessionTool >> tabLook [
	^ BrGlamorousTabSwitcherWithIconAptitude
]

{ #category : 'accessing' }
GtLWorkSessionTool >> workSession: aWorkSession [
	workSession := aWorkSession
]
