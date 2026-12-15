"
I am the phlow tool that opens a workbench: a header with New session and Refresh, the narrow list of work sessions, and the workbench's other views beside it. Selecting a work session opens it in the next pane, so several work sessions can be open in one navigation.
"
Class {
	#name : 'GtLWorkbenchPhlowTool',
	#superclass : 'GtPhlowTool',
	#instVars : [
		'workbench'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLWorkbenchPhlowTool class >> forWorkbench: aWorkbench [
	^ self new workbench: aWorkbench
]

{ #category : 'converting' }
GtLWorkbenchPhlowTool >> asElementDo: aBlock [
	^ aBlock cull: (GtLWorkbenchToolElement new workbench: workbench) cull: self
]

{ #category : 'accessing' }
GtLWorkbenchPhlowTool >> icon [
	^ BrGlamorousVectorIcons robot
]

{ #category : 'accessing' }
GtLWorkbenchPhlowTool >> name [
	^ 'Workbench'
]

{ #category : 'accessing' }
GtLWorkbenchPhlowTool >> object [
	^ workbench
]

{ #category : 'accessing' }
GtLWorkbenchPhlowTool >> tabLook [
	^ BrGlamorousTabSwitcherWithIconAptitude
]

{ #category : 'accessing' }
GtLWorkbenchPhlowTool >> workbench: aWorkbench [
	workbench := aWorkbench
]
