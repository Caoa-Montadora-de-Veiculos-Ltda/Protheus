#INCLUDE "RWMAKE.CH"
#INCLUDE 'TOTVS.CH'
//------------------------------------------------------------------
/*/{Protheus.doc} F070BTOK
			O ponto de entrada F070BTOK será habilitado na confirmação da baixa a receber
@author 	Wanderley M Silva
@since 		10/04/2024
@version 	1.0
@type 		User function
@see        https://tdn.totvs.com/pages/releaseview.action?pageId=6070915

@Obs        Gilvan - Se o campo E1_XBLQREC tiver vazio siginifica que esta AUTORIZADO conforme chave da tabela generica ZB
                   - Caso tenha alguma letra siginifica que ha algum bloqueio ou tratativa a ser feita. 

			X5_CHAVE| X5_DESCRI 
                    | Autorizado p/pgto.                                      
  			*       | Ignorar conta                                           
			A       | Bloq. Analise Fiscal                                    
			B       | Bloq. Conta a Pagar                                     
			C       | Revisado Cockpit                                        
			D       | PCLD - Contabil                                         
			F       | Analise Fiscal Efetuada                                 
			I       | Bloqueio Renbolso                                       
			N       | Bloq. Legal/Tecnico                                     
			P       | Bloq Trart. Pagamento                                   
			R       | Rev. de faturas (MM)                                    
			V       | Bloq. Contas Consumo                                    
			W       | Workflow de Pagamento 
/*/
//-------------------------------------------------------------------
User Function F070BTOK()
	Local lJob  := IsBlind()
	Local lRet  := Empty(SE1->E1_XBLQREC) 

	If !lRet
		If lJob
			FWLogMsg("WARN", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/,;
				"["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][F070BTOK] Título Bloqueado para envio ao Banco. "+;
				"Prefixo: " + RTrim( SE1->E1_PREFIXO ) +;
				" / Número: " + RTrim( SE1->E1_NUM ) +;
				" / Parcela: " + RTrim( SE1->E1_PARCELA ) +;
				" / Tipo: " + RTrim( SE1->E1_TIPO), /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
		Else
			FWAlertWarning("Título bloqueado para envio ao banco.","F070BTOK")
		EndIf
	EndIf

	if lRet .and. FindFunction("U_F0121804")
		//Bloqueio para baixa titulos a receber de origem do EIC
		lRet := U_F0121804()
	Endif

Return(lRet)
