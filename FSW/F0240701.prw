 
#Include 'Protheus.ch'
#Include 'FWMVCDef.ch'
#Include "topconn.ch"

 
 
 /*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  F0240701  º Autor:Eduardo Bego Mantoan  º Data ³  26/11/25   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³Libera contrato para outros usuários e outras filiais	      º±±
±±º          ³ Gestão de Contratos   chamado 407       					  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
 User Function F0240701()

    Local nX        := 0

    Local aEmp      := {}
    Local aGrupos   := StrTokArr(SuperGetMV("F0240701", .F., "000000,000005,000101,000108"),",")
    
    If  CN9->CN9_VLDCTR == "1" // verifica se terá controle de acesso

        DbSelectArea('CPD')

        CPD->(DbSetOrder(1))

        aEmp := FwLoadSM0()

        For nX := 1 To Len(aEmp)
            
            If(!CPD->(DbSeek(xFilial('CPD') + CN9->CN9_NUMERO + '000001' + aEmp[nX][2])))

                RecLock('CPD', .T.)

                    CPD->CPD_FILIAL := xFilial('CPD')
                    CPD->CPD_CONTRA := CN9->CN9_NUMERO
                    CPD->CPD_NUMPLA := '000001' 
                    CPD->CPD_FILAUT := aEmp[nX][2]

                CPD->(MsUnlock())

            EndIf

        Next nX

        DbSelectArea('CNN')

        CNN->(DbSetOrder(2))

        For nX := 1 to Len(aGrupos)

            If(!CNN->(DbSeek(xFilial('CNN') + aGrupos[nX] + CN9->CN9_NUMERO + '001')))

                RecLock('CNN', .T.)

                    CNN->CNN_FILIAL := xFilial('CNN')
                    CNN->CNN_CONTRA := CN9->CN9_NUMERO
                    CNN->CNN_GRPCOD := aGrupos[nX]
                    CNN->CNN_TRACOD := '001'

                CNN->(MsUnlock())

            EndIf

        Next nX

    Endif 

 Return .T.
