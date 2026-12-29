"
I am the start or the end of one change a host service makes, as a Beacon signal: a command run, a spawn, a signal sent to a process.

My data is the intent and the service, and at the end the duration and how the change ended; the native command and its output are not in me. {{gtMethod:GtLHostCallSignal class>>#signalChangeOf:by:during:}} emits me inside the host's gate, so a change the host refuses is no host call, and a logger that fails changes nothing of the call. My origin is the service's host, so a log file takes me only when its emitter accepts that host ({{gtMethod:GtLBeaconEmitter>>#accept:}}).

The host package names no class of this one: {{gtMethod:GtLHostService class>>#callSignals}} finds me by name when this package is loaded, and signals nothing otherwise. The changes the host makes itself, such as a delete of a tree or a rename, are not host calls.
"
Class {
	#name : 'GtLHostCallSignal',
	#superclass : 'GtLBeaconSignal',
	#category : 'Gt4Llm-Operations-Beacon-Signals',
	#package : 'Gt4Llm-Operations-Beacon',
	#tag : 'Signals'
}

{ #category : 'private' }
GtLHostCallSignal class >> nextKey [
	^ 'host-' , UUID new asString36
]

{ #category : 'emitting' }
GtLHostCallSignal class >> signalChangeOf: anIntent by: aHostService during: aBlock [
	"A host call: its start and end signals around aBlock, emitted to every Beacon logger with the service's host as their origin. A logger that fails changes nothing of the call. GtLHostService class>>#callSignals finds me by name; its own signalChangeOf:by:during: signals nothing."

	^ self
		key: self nextKey
		event: 'hostCall'
		data: (Dictionary new
				at: 'intent' put: anIntent asString;
				at: 'service' put: aHostService class name asString;
				yourself)
		around: aBlock
		emit: [ :aSignal | 
			[ aSignal
				origin: aHostService host;
				emit ] on: Error do: [ :anError | anError return: nil ] ]
]
