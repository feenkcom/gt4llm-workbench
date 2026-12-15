"
I am the HTTP server of a session image's MCP service. I bind my socket in the process that starts me, so a taken port is an error its caller handles (the startup run then takes another port), not an unhandled error in my listener that ends a headless image. I keep at most connectionLimit connections: while my handlers are starved by a busy process, my listener answers further connections 503 and closes them, so they cannot use up the image's external semaphores.
"
Class {
	#name : 'GtLGuardedHttpServer',
	#superclass : 'ZnManagingMultiThreadedServer',
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLGuardedHttpServer class >> connectionLimit [
	^ 16
]

{ #category : 'instance creation' }
GtLGuardedHttpServer class >> onPort: aPort [
	^ self new
		port: aPort;
		maximumNumberOfConcurrentConnections: self connectionLimit;
		yourself
]

{ #category : 'private' }
GtLGuardedHttpServer >> bindServerSocket [
	super initializeServerSocket
]

{ #category : 'accessing' }
GtLGuardedHttpServer >> connectionCount [
	^ self lock critical: [ self connections size ]
]

{ #category : 'private' }
GtLGuardedHttpServer >> initializeServerSocket [
	"The socket start bound in its caller's process is kept; the listener binds again only after its socket became invalid."

	(serverSocket notNil and: [ serverSocket isValid ]) ifTrue: [ ^ self ].
	super initializeServerSocket
]

{ #category : 'starting' }
GtLGuardedHttpServer >> start [
	self bindServerSocket.
	super start
]
