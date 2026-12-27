"
I am the example launcher's image endpoint for an image that keeps no installation lock, as a work session's image without an installation of its own.

I answer no installation lock ({{gtMethod:GtLProcessImageEndpoint>>#installationLock}}); the rest is {{gtClass:GtLExampleLauncherEndpoint}}'s. {{gtMethod:GtLLauncherExamples>>#aStartWithoutAnInstallationLockFailsWhenItsImageProcessEndsAtOnce}} uses me.
"
Class {
	#name : 'GtLExampleUnlockedLauncherEndpoint',
	#superclass : 'GtLExampleLauncherEndpoint',
	#category : 'Gt4Llm-Operations-Images-Examples-Support',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLExampleUnlockedLauncherEndpoint >> installationLock [
	^ nil
]
