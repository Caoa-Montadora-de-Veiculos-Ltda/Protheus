#Include "TOTVS.ch"


/*/{Protheus.doc} F0113410 
Rotina para geracao automatica do Codigo do Cliente/Fornecedor
Ex: Pode ser utilizada para substituir a Funcao GETSXENUM()
@author     Plinio Ribeiro
@since      14/04/2026
@params     cAlias  ,Character  ,Alias da Tabela: SA1;SA2
            cLast   ,Charcater  ,Informa o limite final da busca: Ex: 999999 ou ZZZZZZ
            cFind   ,Character  ,Tipo da busca: P=Primeiro numero disponivel;U=Maior numero + 1
@return     cNewCod ,Character  ,Numero do codigo disponivel
*/
User Function F0113410(cAlias,cLast,cFind)

	Local aFwArea	As Character
	Local cNewCod	As Character
	Local cMaxCod	As Character
	Local cField	As Character
    Local nLen      As Numeric

	Default	cAlias	:= "SA2"
    Default cLast   := "9"
	Default	cFind	:= "P"

	If (cAlias	:= 	AllTrim(cAlias)) <> "SA2"
		cAlias 	:= 	"SA1"
	EndIf

	cField	:= SubStr(cAlias,2) + "_COD"	
    nLen    := GetSX3Cache(cField,"X3_TAMANHO")

	cNewCod := Replicate("0",nLen)
	cMaxCod := Left(Replicate(cLast,nLen),nLen)

	aFwArea	:= (cAlias)->(FwGetArea())

	If cFind == "U"	//Maior numero encontrado (inclusive deletados)
		cNewCod := MpSysExecScalar(ChangeQuery("SELECT NVL(MAX("+cField+"),'"+cNewCod+"') ULTCOD FROM "	;
				+  RetsqlName(cAlias)+" WHERE "+cField+" BETWEEN '"+cNewCod+"' AND '"+cMaxCod+"'"),"ULTCOD")
	EndIf

	//Verifica o proximo numero disponivel (inclusive deletados)
	If cNewCod < cMaxCod
		cNewCod	:= Soma1(cNewCod)
		(cAlias)->(DbSetOrder(1)) //A2_FILIAL+A2_COD+A2_LOJA
		SET DELETED OFF
		While cNewCod < cMaxCod .And. (cAlias)->(DbSeek(xFilial(cAlias)+cNewCod))
			cNewCod	:= Soma1(cNewCod)
		End
		SET DELETED ON
	EndIf

	RestArea(aFwArea)

Return cNewCod
