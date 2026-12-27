"
I am the Workbench tab of a workbench's inspector, the first tool of {{gtMethod:GtLWorkbench>>#gtDefaultInspectorTool}}.

I show a {{gtClass:GtLWorkbenchToolElement}}: a header with New session, Refresh and the actions menu above the workbench's views, the Sessions list first. Build me with {{gtMethod:GtLWorkbenchPhlowTool class>>#forWorkbench:}}.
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
