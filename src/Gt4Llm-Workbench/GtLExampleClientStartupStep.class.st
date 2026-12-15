"
I am a client-shaped image-side startup step for examples (GtLStartupStep, here a block step) whose class lives outside the session package, as a client's would. A spec that lists me among its startup steps brings my package into a fresh session image, because the bootstrap packages come from the packages of the image-side strategies: a client only subclasses and adds its step to a spec or a profile.
"
Class {
	#name : 'GtLExampleClientStartupStep',
	#superclass : 'GtLBlockStartupStep',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'persistence' }
GtLExampleClientStartupStep class >> jsonType [
	^ 'example.client'
]
