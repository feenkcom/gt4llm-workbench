"
I am a client-shaped lifecycle hook for examples: a client's daemon that the workbench image starts before every start of the image, whose port the image gets.

I show how a client adds work at fixed points of a work session's lifecycle with a subclass of {{gtClass:GtLLifecycleHook}} in a spec's lifecycle hooks:
- Before every start my {{gtClass:GtLExampleStartDaemonAction}} starts the daemon on the port the workbench reserved for its service and persists the port it bound in the work session's services; {{gtMethod:GtLExampleDaemonHook>>#imageArgumentsFor:}} then gives it to the image as `--daemonPort=`.
- When the workbench image resumes an image that restarted itself after a self-update, my {{gtClass:GtLExampleGiveDaemonPortAction}} gives the restarted image that port again, as the Resume plan read it.

My {{gtMethod:GtLExampleDaemonHook class>>#starter:}} block stands for the client's daemon start (it gets the reserved port and answers the bound one); it is not persisted, so my start action finds it in the spec when it runs. Used by {{gtClass:GtLLifecycleHookExamples}} ({{gtMethod:GtLLifecycleHookExamples>>#theResumeReadsTheDaemonPortAsAFact}}), {{gtClass:GtLWorkbenchLifecycleExamples}}, {{gtClass:GtLWorkbenchStartExamples}}, {{gtClass:GtLWorkbenchPortExamples}} and {{gtClass:GtLWorkbenchJsonFormatExamples}}.
"
Class {
	#name : 'GtLExampleDaemonHook',
	#superclass : 'GtLLifecycleHook',
	#instVars : [
		'starter'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'persistence' }
GtLExampleDaemonHook class >> jsonType [
	^ 'example.daemon'
]

{ #category : 'instance creation' }
GtLExampleDaemonHook class >> starter: aBlock [
	^ self new setStarter: aBlock
]

{ #category : 'actions' }
GtLExampleDaemonHook >> actionsAt: aPoint for: aWorkSession [
	aPoint = #beforeEveryStart
		ifTrue: [ ^ {GtLExampleStartDaemonAction service: self serviceName} ].
	aPoint = #resumeAfterSelfUpdate
		ifTrue: [ ^ {GtLExampleGiveDaemonPortAction
					service: self serviceName
					port: (self portIn: aWorkSession)} ].
	^ #()
]

{ #category : 'steps' }
GtLExampleDaemonHook >> imageArgumentsFor: aWorkSession [
	^ (aWorkSession services
		detect: [ :each | each name = self serviceName ]
		ifNone: [ nil ])
		ifNil: [ #() ]
		ifNotNil: [ :aService | 
			aService boundPort
				ifNil: [ #() ]
				ifNotNil: [ :aPort | {'--daemonPort=' , aPort printString} ] ]
]

{ #category : 'accessing' }
GtLExampleDaemonHook >> portIn: aWorkSession [
	"The port the daemon bound at the last start, as the work session persisted it; nil when the work session has no daemon service or its daemon never bound, which the action says when it runs."

	^ (aWorkSession services
		detect: [ :each | each name = self serviceName ]
		ifNone: [ nil ]) ifNotNil: [ :aService | aService boundPort ]
]

{ #category : 'accessing' }
GtLExampleDaemonHook >> serviceName [
	^ 'daemon'
]

{ #category : 'initialization' }
GtLExampleDaemonHook >> setStarter: aBlock [
	starter := aBlock
]

{ #category : 'accessing' }
GtLExampleDaemonHook >> starter [
	"Stands for the client's daemon start: it gets the reserved port and answers the bound one. Without one the daemon binds the port it gets."

	^ starter ifNil: [ [ :aPort | aPort ] ]
]
