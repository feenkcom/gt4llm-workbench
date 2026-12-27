"
I am the live object that reaches one image for the image actions.

The image actions ({{gtClass:GtLImageAction}}) are data in a plan; I am what they act on, found through the step's target ({{gtMethod:GtLImageTarget>>#imageEndpoint}}). I answer the process identity of the image, its pid and start time ({{gtMethod:GtLImageEndpoint>>#identity}}), and the resource key of the installation it runs from, which a start claims ({{gtMethod:GtLImageEndpoint>>#installationKey}}). I do what the actions ask: start the image ({{gtMethod:GtLImageEndpoint>>#start:}}) and wait for its startup status, connect and verify its control channel (the connection through which the image is asked to evaluate source), evaluate source in it, ask its watchdog to interrupt a busy process, save and quit, quit, kill, and wait for its exit.

Every method here is a subclass's: {{gtClass:GtLProcessImageEndpoint}} holds the rules of an image that is a process of a host, and a consumer subclasses it for its own kind of image.
"
Class {
	#name : 'GtLImageEndpoint',
	#superclass : 'Object',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'testing' }
GtLImageEndpoint >> canEvaluate [
	"Whether my image answers through a verified control channel now."

	^ self subclassResponsibility
]

{ #category : 'starting' }
GtLImageEndpoint >> checkNoLiveImage: aStep [
	"Fails when an image process of my installation is alive, asked on fresh state."

	^ self subclassResponsibility
]

{ #category : 'checking' }
GtLImageEndpoint >> checkRestarted: aStep [
	"Fails unless I adopted the image that restarted itself and its control channel is verified; changes nothing."

	^ self subclassResponsibility
]

{ #category : 'channel' }
GtLImageEndpoint >> connectChannel: aStep [
	^ self subclassResponsibility
]

{ #category : 'channel' }
GtLImageEndpoint >> evaluate: aSourceString in: aStep [
	"The plain value my image answers for aSourceString (nil, a boolean, a number, a string, an array or a dictionary with string keys); fails with the image's error, and when the value is not plain, naming its class."

	^ self subclassResponsibility
]

{ #category : 'stopping' }
GtLImageEndpoint >> findLiveImage: aStep [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLImageEndpoint >> identity [
	"The process identity (GtLProcessIdentity: pid and start time) of the image I hold, or nil."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLImageEndpoint >> installationKey [
	"The resource key an image start claims (GtLOperationRunner>>#critical:during:): the canonical key of the installation my image runs from."

	^ self subclassResponsibility
]

{ #category : 'testing' }
GtLImageEndpoint >> isImageAlive [
	"Whether the process I hold is alive, asked now."

	^ self subclassResponsibility
]

{ #category : 'stopping' }
GtLImageEndpoint >> kill: aStep [
	^ self subclassResponsibility
]

{ #category : 'stopping' }
GtLImageEndpoint >> quit: aStep [
	^ self subclassResponsibility
]

{ #category : 'interrupting' }
GtLImageEndpoint >> requestInterrupt: aStep [
	"Asks my image's watchdog to suspend the process that keeps the image from answering, by a way a busy process cannot block."

	^ self subclassResponsibility
]

{ #category : 'stopping' }
GtLImageEndpoint >> saveAndQuit: aStep [
	^ self subclassResponsibility
]

{ #category : 'starting' }
GtLImageEndpoint >> start: aStep [
	"Spawns my image process, owned by aStep, and records its identity."

	^ self subclassResponsibility
]

{ #category : 'stopping' }
GtLImageEndpoint >> waitForExit: aStep [
	"Waits until my process ended (TERM, then KILL after the stop timeout), then forgets it."

	^ self subclassResponsibility
]

{ #category : 'interrupting' }
GtLImageEndpoint >> waitForInterruptReport: aStep [
	"Waits until my image's watchdog reports the process it suspended, of my image's VM session; fails when it does not answer in time. The report's summary is aStep's message."

	^ self subclassResponsibility
]

{ #category : 'starting' }
GtLImageEndpoint >> waitUntilReady: aStep causedBy: anOperationId [
	"Waits for the status my image writes for the Start anOperationId (its cause), and fails at once when that status failed. Puts the output boundPorts of aStep."

	^ self subclassResponsibility
]
