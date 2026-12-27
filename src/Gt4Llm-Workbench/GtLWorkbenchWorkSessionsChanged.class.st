"
I am announced by a workbench when its list of work sessions changed: one added or removed, or the `sessions/` folder scanned again.

The workbench tool, the Start card and the workbench's own views update on me. {{gtClass:GtLWorkbenchCategoriesChanged}}, my subclass, is announced when the categories changed.
"
Class {
	#name : 'GtLWorkbenchWorkSessionsChanged',
	#superclass : 'Announcement',
	#instVars : [
		'workbench'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'accessing' }
GtLWorkbenchWorkSessionsChanged >> workbench [
	^ workbench
]

{ #category : 'accessing' }
GtLWorkbenchWorkSessionsChanged >> workbench: aWorkbench [
	workbench := aWorkbench
]
