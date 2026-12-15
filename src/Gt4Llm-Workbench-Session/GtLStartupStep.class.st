"
I am one image-side startup step of a work session. A step is fatal (its failure fails the startup) or best effort, and is idempotent: GtLStartupRun runs the steps once per VM session.
"
Class {
	#name : 'GtLStartupStep',
	#superclass : 'GtLWorkbenchStrategy',
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'testing' }
GtLStartupStep class >> isAbstract [
	^ self == GtLStartupStep
]

{ #category : 'persistence' }
GtLStartupStep class >> jsonRole [
	^ #startupStep
]

{ #category : 'accessing' }
GtLStartupStep >> isFatal [
	^ true
]

{ #category : 'running' }
GtLStartupStep >> runIn: aStartupRun [
	self subclassResponsibility
]

{ #category : 'testing' }
GtLStartupStep >> startsService: aName [
	^ false
]
