"
I am a package exporter for examples: one small file per package, so a Create in a memory workbench writes its bootstrap export without serializing the packages.
"
Class {
	#name : 'GtLFakePackageExporter',
	#superclass : 'GtLPackageExporter',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'exporting' }
GtLFakePackageExporter >> exportOf: thePackageNames [
	| theFiles |
	theFiles := (thePackageNames
			collect: [ :each | (each , '/package.st') -> ('Package { #name : ''' , each , ''' }') ])
			asOrderedDictionary.
	^ {theFiles.
		self digestOfFiles: theFiles}
]
