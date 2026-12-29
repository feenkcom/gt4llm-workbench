"
I am the first tab of a work session's inspector, the work session tool: its tinted header above its views ({{gtClass:GtLWorkSessionToolElement}}).

{{gtMethod:GtLWorkSession>>#gtDefaultInspectorTool}} puts me first and keeps GT's inspector as a second tab, so a work session opens on me wherever GT inspects it.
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
