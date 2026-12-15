"
I am announced by a workbench on its own announcer when it is deactivated (the workbench is disabled in the image). Its open tools and cards show why it refuses to act; GtLWorkbenchDeactivationLifted, announced when the deactivation is lifted, and GtLWorkbenchActivated clear that.
"
Class {
	#name : 'GtLWorkbenchDeactivated',
	#superclass : 'Announcement',
	#instVars : [
		'workbench'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'instance creation' }
GtLWorkbenchDeactivated class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'initialization' }
GtLWorkbenchDeactivated >> setWorkbench: aWorkbench [
	workbench := aWorkbench
]

{ #category : 'accessing' }
GtLWorkbenchDeactivated >> workbench [
	^ workbench
]
