"
I am the extension point for work the manager image does at fixed points of a work session's lifecycle, such as starting a service the session image needs. My steps run before every start (after the ports are reserved), after the image is ready, after the agent launch, before the image stops, and when the manager resumes an image that restarted itself after a self-update; I may also add words to the image's command line (imageArgumentsFor:) and change the prompt (promptFor:given:). A client subclasses me and adds an instance to a spec's manager hooks, as GtLExampleDaemonHook shows.
"
Class {
	#name : 'GtLManagerHook',
	#superclass : 'GtLWorkbenchStrategy',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLManagerHook class >> isAbstract [
	^ self == GtLManagerHook
]

{ #category : 'persistence' }
GtLManagerHook class >> jsonRole [
	^ #managerHook
]

{ #category : 'steps' }
GtLManagerHook >> addAfterAgentLaunchStepsTo: anOperation for: aWorkSession [
	
]

{ #category : 'steps' }
GtLManagerHook >> addAfterImageReadyStepsTo: anOperation for: aWorkSession [
	
]

{ #category : 'steps' }
GtLManagerHook >> addBeforeEveryStartStepsTo: anOperation for: aWorkSession [
	
]

{ #category : 'steps' }
GtLManagerHook >> addBeforeStopStepsTo: anOperation for: aWorkSession [
	
]

{ #category : 'steps' }
GtLManagerHook >> addResumeAfterSelfUpdateStepsTo: anOperation for: aWorkSession [
	
]

{ #category : 'steps' }
GtLManagerHook >> imageArgumentsFor: aWorkSession [
	"Appended to the image's command line, after the startup script."

	^ #()
]

{ #category : 'prompting' }
GtLManagerHook >> promptFor: aPrompt given: aWorkSession [
	^ aPrompt
]
