"
I am announced by a workbench on its own announcer when its deactivation is lifted, before it tries to activate again.

That activation may be refused, when another workbench image holds the lease: then no {{gtClass:GtLWorkbenchActivated}} follows, and the open tools and cards show why the workbench is read-only instead of the deactivation ({{gtClass:GtLWorkbenchDeactivated}}).
"
Class {
	#name : 'GtLWorkbenchDeactivationLifted',
	#superclass : 'Announcement',
	#instVars : [
		'workbench'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'instance creation' }
GtLWorkbenchDeactivationLifted class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'initialization' }
GtLWorkbenchDeactivationLifted >> setWorkbench: aWorkbench [
	workbench := aWorkbench
]

{ #category : 'accessing' }
GtLWorkbenchDeactivationLifted >> workbench [
	^ workbench
]
