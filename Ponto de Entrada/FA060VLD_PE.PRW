#INCLUDE "RWMAKE.CH"
#INCLUDE 'TOTVS.CH'
//------------------------------------------------------------------
/*/{Protheus.doc} FA060VLD
			Ponto de entrada com objetivo de criar uma regra de validação, para permitir ou bloquear a seleção do título na geração do borderô.     
@author 	Wanderley M Silva
@since 		10/04/2024
@version 	1.0
@type 		User function
@see        https://tdn.totvs.com/pages/releaseview.action?pageId=465394171
/*/
//-------------------------------------------------------------------
User Function FA060VLD()

    Local cAlias   := ParamIxb[2]
    Local lJob     := If( IsBlind(),.T.,.F.)
    Local lRet     := .T.
    Local aAreaSE1 := SE1->(FWGetArea())
    Local cXBLQREC := ""

    

    cXBLQREC := Posicione("SE1",1,(cAlias)->(E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+E1_CLIENTE+E1_LOJA),"E1_XBLQREC")

    lRet := Empty(cXBLQREC)

    If !lRet
        If lJob
            FWLogMsg("WARN", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/,;
            "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][FA060VLD] Título Bloqueado para envio ao Banco. "+;
            "Prefixo: " + RTrim( (cAlias)->E1_PREFIXO ) +;
            " / Número: " + RTrim( (cAlias)->E1_NUM ) +;
            " / Parcela: " + RTrim( (cAlias)->E1_PARCELA ) +;
            " / Tipo: " + RTrim( (cAlias)->E1_TIPO), /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
        Else
            FWAlertWarning("Título bloqueado para envio ao banco.","FA060VLD")
        EndIf
    EndIf

    FWRestArea(aAreaSE1)

Return(lRet)
