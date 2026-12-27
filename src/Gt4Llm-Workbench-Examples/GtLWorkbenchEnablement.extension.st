Extension { #name : 'GtLWorkbenchEnablement' }

{ #category : '*Gt4Llm-Workbench-Examples' }
GtLWorkbenchEnablement class >> activation: anActivation sessionManager: aSessionManager homes: aCollection [
	"For examples: the workbench of anActivation, aSessionManager, the GtHome elements of aCollection and an announcer of my own instead of the image's."

	^ self new
		setActivation: anActivation
		sessionManager: aSessionManager
		homes: aCollection
]

{ #category : '*Gt4Llm-Workbench-Examples' }
GtLWorkbenchEnablement >> codeLayout: aLayout [
	codeLayout := aLayout
]

{ #category : '*Gt4Llm-Workbench-Examples' }
GtLWorkbenchEnablement >> defaultWorkbench: aWorkbench [
	defaultWorkbench := aWorkbench.
	codeLayout ifNil: [ codeLayout := aWorkbench layout ]
]

{ #category : '*Gt4Llm-Workbench-Examples' }
GtLWorkbenchEnablement >> environmentVariables: aDictionary [
	environmentVariables := aDictionary.
	activation
		ifNotNil: [ :anActivation | anActivation environmentVariables: aDictionary ]
]

{ #category : '*Gt4Llm-Workbench-Examples' }
GtLWorkbenchEnablement >> pretendANewSession [
	"As in the next VM session, before the startup handler ran: a wait for the next start is over."

	waitingSession ifNotNil: [ waitingSession := Object new ]
]

{ #category : '*Gt4Llm-Workbench-Examples' }
GtLWorkbenchEnablement >> setActivation: anActivation sessionManager: aSessionManager homes: aCollection [
	"An example's enablement sees no variable of the real environment: it shares the dictionary of its activation. The folder of its workbench is its default."

	activation := anActivation.
	sessionManager := aSessionManager.
	homes := aCollection.
	announcer := Announcer new.
	environmentVariables := anActivation
			ifNil: [ Dictionary new ]
			ifNotNil: [ anActivation environmentVariables ].
	anActivation ifNotNil: [ codeLayout := anActivation workbench layout ]
]
