
#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "FWEditPanel.CH"
#INCLUDE "TBICONN.CH"
#Include "Totvs.ch"

#DEFINE CRLF CHR(13)+CHR(10)

/*/{Protheus.doc} u_EVSGBCO() 

Busca arquivos da Danfe e XML

@author Everson Santana - EVS+
@since 06/09/2024
@version 1.0
/*/

User Function EVSGDANF(vExcArq,vExt)

	Local cExcArq       := vExcArq
	Local cExt          := vExt
	Local  cDirDocs := ""
	Private cStartPath  :="" // AllTrim(SuperGetMv("MV_DIRNFE",.F.,'\DANFE\'))
	Private cTemp       := getTempPath()

	If !Empty(cExcArq)
		cExcArq := alltrim(cExcArq)+cExt

		If MsMultDir()
			cDirDocs := MsRetPath( cExcArq )
		Else
			cDirDocs := MsDocPath()
		Endif

		cDirDocs  := MsDocRmvBar( cDirDocs )
		cStartPath := cDirDocs + "\" + cExcArq

		CpyS2T(cStartPath,cTemp+"\")

		ShellExecute("OPEN", cExcArq, "", cTemp,1)
	EndIf
Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EVSCOLXML
Busca XML do documento a ser importado

@author	Everson Santana - EVS+
@since		18/05/2021
@version	12.1.17
/*/
//-------------------------------------------------------------------   

User Function EVSCOLXML(cFilSDS,cDoc,cSerie,cFornece,cLoja)

	Local aArea		:= GetArea()
	Local cQry		:= ""
	Local cQXML		:= GetNextAlias()
	Local cXML		:= ""
	Local cXMLEncod	:= ""
	Local nHdl  	:= 0
	Local nPosPesq	:= 0
	Local cDirect  := GetTempPath()
	Local cArquivo := ""

	//Cria o arquivo
	cQry	:= " SELECT DS_ARQUIVO, DS_CHVNFOR"
	cQry 	+= " FROM " + RetSqlName("SDS") + " SDS"
	cQry	+= " WHERE SDS.DS_FILIAL = '" + cFilSDS + "' "
	cQry	+= " AND SDS.DS_DOC = '" + cDoc + "' "
	cQry	+= " AND SDS.DS_SERIE = '" + cSerie + "' "
	cQry	+= " AND SDS.DS_FORNEC = '" + cFornece + "' "
	cQry	+= " AND SDS.DS_LOJA = '" + cLoja + "' "
	cQry	+= " AND SDS.D_E_L_E_T_ = ' '"

	cQry := ChangeQuery(cQry)

	dbUseArea(.T.,"TOPCONN",TCGenQry(,,cQry),cQXML,.T.,.T.)

	If (cQXML)->(!EOF())
		cXML := GetAdvFval("CKO","CKO_XMLRET",Alltrim((cQXML)->DS_ARQUIVO),1)

		If !Empty(cXML)
			If !Empty(cXML)
				If SubStr(cXML,1,1) != "<"
					nPosPesq := At("<",cXML)
					cXML  := SubStr(cXML,nPosPesq,Len(cXML))		// Remove caracteres estranhos antes da abertura da tag inicial do arquivo
				EndIf
			EndIf

			cArquivo := Alltrim((cQXML)->DS_CHVNFOR)+".XML"

			nHdl := fCreate(cDirect+cArquivo)

			cXMLEncod := EncodeUtf8(cXML)

			fWrite(nHdl,cXMLEncod)

			fClose(nHdl)

			ShellExecute("OPEN", cArquivo, "", cDirect, 0)

		Endif
	Endif

	(cQXML)->(DbCloseArea())

	RestArea(aArea)

Return
