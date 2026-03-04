#Include "Totvs.ch"
#Include "Prtopdef.ch"
#Include "Tbiconn.ch"


/*/{Protheus.doc} FA740BRW
    O ponto de entrada FA740BRW foi desenvolvido para adicionar itens no menu da mBrowse. 
    Retorna array com os novas op��es e manda como par�metro o array com as op��es padr�o.
@type function
@version  
@author Ronaldo Dantas
@since 09/05/2025
@return aBotao array com o bot�o novo 
/*/
User Function FA740BRW()
	Local aBotao    :=	{} As Array

	aAdd(aBotao, {'Boletos - CAOA',"U_GeraBol()"       , 0 , 3    })

Return(aBotao)

User Function GeraBol()
Local cPerg		:= "CMVBOLVEI"

	If Pergunte(cPerg)
		U_RF01B062(/*xBanco*/MV_PAR02,/*xAgencia*/MV_PAR03,/*xConta*/MV_PAR04,/*xSubCt*/MV_PAR01,/*lSetup*/,/*cNotIni*/,/*cNotFim*/,/*cSerie*/,SE1->(E1_FILIAL+E1_PREFIXO+E1_NUM))
	EndIf
Return
