"
I am a startup step of a session image: I mark the image's worlds with the work session, so that a window shows which work session it belongs to. My failure does not stop the startup.
"
Class {
	#name : 'GtLMarkWorldsStep',
	#superclass : 'GtLStartupStep',
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLMarkWorldsStep class >> jsonType [
	^ 'markWorlds'
]

{ #category : 'accessing' }
GtLMarkWorldsStep >> isFatal [
	^ false
]

{ #category : 'accessing' }
GtLMarkWorldsStep >> label [
	^ 'Mark worlds'
]

{ #category : 'running' }
GtLMarkWorldsStep >> runIn: aStartupRun [
	aStartupRun imageEnvironment markWorldsFor: aStartupRun
]
