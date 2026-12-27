"
Operations on images and their installations, built on {{gtPackage:Gt4Llm-Operations}}.

Its actions download a verified file ({{gtClass:GtLDownloadAction}}), check the free disk space, create folders that only their marker lets an undo delete ({{gtClass:GtLMarkedFolderAction}}), and move folders to a trash instead of deleting them ({{gtClass:GtLMoveToTrashAction}}); {{gtClass:GtLImageTarget}} is a target that holds one image. The examples are in `Gt4Llm-Operations-Images-Examples`.
"
Class {
	#name : 'ManifestGt4LlmOperationsImages',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Operations-Images-Manifest',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Manifest'
}
