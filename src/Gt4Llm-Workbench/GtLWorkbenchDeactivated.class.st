"
I am announced by a workbench on its own announcer when it is deactivated ({{gtMethod:GtLWorkbench>>#deactivateBecause:}}).

That happens when the workbench is disabled in the image, when the image's workbench moved to another root, or when a script deactivated it.

Its open tools and cards show the reason why it refuses to act, with New session disabled. {{gtClass:GtLWorkbenchDeactivationLifted}} and {{gtClass:GtLWorkbenchActivated}} clear that.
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
